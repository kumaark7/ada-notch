#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
// Modified for FalseLight. See NOTICE for upstream attribution.

mod desktop_clock;
mod droptarget;
mod mascot;
mod notch_theme;
mod shell;
mod update;

use windows::core::{w, Result};
use windows::Win32::Foundation::{CloseHandle, GetLastError, ERROR_ALREADY_EXISTS, HANDLE};
use windows::Win32::System::Ole::{OleInitialize, OleUninitialize};
use windows::Win32::System::Threading::CreateMutexW;
use windows::Win32::UI::HiDpi::{
    SetProcessDpiAwarenessContext, DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2,
};
use windows::Win32::UI::Shell::SetCurrentProcessExplicitAppUserModelID;

struct Instance(HANDLE);

impl Drop for Instance {
    fn drop(&mut self) {
        unsafe {
            let _ = CloseHandle(self.0);
        }
    }
}

fn main() -> Result<()> {
    unsafe {
        let _mutex = Instance(CreateMutexW(
            None,
            false,
            w!("Local\\FalseLight.SingleInstance"),
        )?);
        if GetLastError() == ERROR_ALREADY_EXISTS {
            return Ok(());
        }
        ada_core::store::init().map_err(|err| {
            windows::core::Error::new(windows::Win32::Foundation::E_FAIL, err.to_string())
        })?;
        SetCurrentProcessExplicitAppUserModelID(w!("FalseLight.Notch"))?;
        // OLE (STA) on the UI thread: needed for drag-and-drop with the shelf.
        OleInitialize(None)?;
        let _ = SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
        let result = shell::run();
        OleUninitialize();
        result
    }
}
