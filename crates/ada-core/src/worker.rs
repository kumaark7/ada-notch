// Modified for FalseLight. See NOTICE for upstream attribution.
//! Background threads and the bridge back to the UI thread.
//!
//! Pages never touch UI state from a worker. A worker sends its results over an
//! `std::sync::mpsc` channel owned by the page and then calls [`Waker::wake`],
//! which posts a message so the UI thread calls `Page::poll` on every page.

use std::collections::VecDeque;
use std::os::windows::io::AsRawHandle;
use std::sync::atomic::{AtomicBool, AtomicIsize, Ordering};
use std::sync::{Condvar, Mutex};
use std::thread::{self, JoinHandle};
use std::time::{Duration, Instant};

use windows::core::{Error, Interface, Result, RuntimeType};
use windows::Foundation::{AsyncStatus, IAsyncInfo, IAsyncOperation, IAsyncOperationWithProgress};
use windows::Storage::Streams::DataReaderLoadOperation;
use windows::Win32::Foundation::{E_ABORT, HANDLE, HWND, LPARAM, WPARAM};
use windows::Win32::System::WinRT::{RoInitialize, RoUninitialize, RO_INIT_MULTITHREADED};
use windows::Win32::System::IO::CancelSynchronousIo;
use windows::Win32::UI::WindowsAndMessaging::{PostMessageW, WM_APP};

use crate::gfx::Color;

/// Posted to the shell window when a worker has results: the shell must call
/// `Page::poll` on every page.
pub const WM_APP_WAKE: u32 = WM_APP + 1;
/// Posted to the shell window when [`send`] queued a command: the shell must
/// call [`drain_commands`] and handle each [`ShellCmd`].
pub const WM_APP_CMD: u32 = WM_APP + 3;

#[derive(Clone, Copy)]
pub struct Waker {
    hwnd: isize,
}

impl Waker {
    /// Creates the waker for the shell window. It also records the window as
    /// the target of [`send`] / [`peek`] (process-wide, so create it with the
    /// shell's main window before pages are built).
    pub fn new(hwnd: HWND) -> Self {
        SHELL_HWND.store(hwnd.0 as isize, Ordering::Relaxed);
        Self {
            hwnd: hwnd.0 as isize,
        }
    }

    /// Posts `WM_APP_WAKE` to the shell window (callable from any thread).
    pub fn wake(&self) {
        if stopping() {
            return;
        }
        unsafe {
            let _ = PostMessageW(HWND(self.hwnd as _), WM_APP_WAKE, WPARAM(0), LPARAM(0));
        }
    }
}

/// A short message shown by briefly growing the collapsed notch ("peek"),
/// e.g. a notification or "Focus time is over".
#[derive(Clone, Debug)]
pub struct Peek {
    /// Segoe Fluent Icons glyph or a color emoji (see `emoji`).
    pub icon: String,
    /// True if `icon` is a color emoji rather than a Fluent Icons glyph.
    pub emoji: bool,
    pub accent: Color,
    pub title: String,
    pub body: String,
    /// How long it stays before the notch shrinks back.
    pub seconds: f32,
}

/// Requests to the shell that may come from any thread. The shell receives
/// them via [`drain_commands`] after `WM_APP_CMD`.
pub enum ShellCmd {
    /// Show a short message (see [`Peek`]); the shell decides how.
    Peek(Peek),
    /// Settings changed: re-read settings.txt and rebuild the page list.
    ReloadSettings,
}

/// Window that receives `WM_APP_CMD`; set by [`Waker::new`].
static SHELL_HWND: AtomicIsize = AtomicIsize::new(0);
static COMMANDS: Mutex<VecDeque<ShellCmd>> = Mutex::new(VecDeque::new());
static STOPPING: AtomicBool = AtomicBool::new(false);
static WORKERS: Mutex<Vec<JoinHandle<()>>> = Mutex::new(Vec::new());
static WAIT_LOCK: Mutex<()> = Mutex::new(());
static WAIT_CHANGED: Condvar = Condvar::new();

pub fn stopping() -> bool {
    STOPPING.load(Ordering::Acquire)
}

/// Returns true when shutdown interrupts the wait.
pub fn wait(duration: Duration) -> bool {
    let guard = WAIT_LOCK.lock().unwrap();
    let _ = WAIT_CHANGED
        .wait_timeout_while(guard, duration, |_| !stopping())
        .unwrap();
    stopping()
}

pub fn wait_for<T: RuntimeType + 'static>(op: IAsyncOperation<T>) -> Result<T> {
    wait_until(op, Instant::now() + Duration::from_secs(10))
}

pub fn wait_until<T: RuntimeType + 'static>(
    op: IAsyncOperation<T>,
    deadline: Instant,
) -> Result<T> {
    wait_status(&op.cast()?, deadline)?;
    op.GetResults()
}

pub fn wait_progress<T: RuntimeType + 'static, P: RuntimeType + 'static>(
    op: IAsyncOperationWithProgress<T, P>,
    deadline: Instant,
) -> Result<T> {
    wait_status(&op.cast()?, deadline)?;
    op.GetResults()
}

pub fn wait_load(op: DataReaderLoadOperation, deadline: Instant) -> Result<u32> {
    wait_status(&op.cast()?, deadline)?;
    op.GetResults()
}

fn wait_status(op: &IAsyncInfo, deadline: Instant) -> Result<()> {
    loop {
        let remaining = deadline.saturating_duration_since(Instant::now());
        if stopping() || remaining.is_zero() {
            let _ = op.Cancel();
            return Err(Error::new(
                E_ABORT,
                "FalseLight operation timed out or was cancelled",
            ));
        }
        if op.Status()? != AsyncStatus::Started {
            return Ok(());
        }
        wait(remaining.min(Duration::from_millis(25)));
    }
}

/// Called on the shell thread after dropping the pages and before destroying the HWND.
pub fn shutdown() {
    {
        let _guard = WAIT_LOCK.lock().unwrap();
        STOPPING.store(true, Ordering::Release);
    }
    SHELL_HWND.store(0, Ordering::Release);
    WAIT_CHANGED.notify_all();
    let workers = std::mem::take(&mut *WORKERS.lock().unwrap());
    // A shelf or Steam library may be backed by an unavailable network share.
    // Cancel pending I/O while the threads unwind through their normal code.
    while workers.iter().any(|worker| !worker.is_finished()) {
        for worker in &workers {
            if !worker.is_finished() {
                unsafe {
                    let _ = CancelSynchronousIo(HANDLE(worker.as_raw_handle()));
                }
            }
        }
        thread::sleep(Duration::from_millis(20));
    }
    for worker in workers {
        let _ = worker.join();
    }
    COMMANDS.lock().unwrap().clear();
}

/// Queues a command for the shell and posts `WM_APP_CMD` to its window
/// (callable from any thread; the command waits in the queue until the shell
/// window exists).
pub fn send(cmd: ShellCmd) {
    if stopping() {
        return;
    }
    if let Ok(mut q) = COMMANDS.lock() {
        q.push_back(cmd);
    }
    let hwnd = SHELL_HWND.load(Ordering::Relaxed);
    if hwnd != 0 {
        unsafe {
            let _ = PostMessageW(HWND(hwnd as _), WM_APP_CMD, WPARAM(0), LPARAM(0));
        }
    }
}

/// Shows a peek (callable from any thread).
pub fn peek(peek: Peek) {
    send(ShellCmd::Peek(peek));
}

/// Takes all queued commands (shell side).
pub fn drain_commands() -> Vec<ShellCmd> {
    COMMANDS
        .lock()
        .map(|mut q| q.drain(..).collect())
        .unwrap_or_default()
}

/// Spawns a named thread with the Windows Runtime initialized (MTA), so WinRT
/// calls such as `HttpClient` and `.get()` on async operations work inside it.
pub fn spawn<F>(name: &str, f: F)
where
    F: FnOnce() + Send + 'static,
{
    let mut workers = WORKERS.lock().unwrap();
    if stopping() {
        return;
    }
    workers.retain(|worker| !worker.is_finished());
    if let Ok(worker) = thread::Builder::new()
        .name(format!("falselight-{name}"))
        .spawn(move || {
            if unsafe { RoInitialize(RO_INIT_MULTITHREADED) }.is_ok() {
                f();
                unsafe { RoUninitialize() };
            }
        })
    {
        workers.push(worker);
    }
}
