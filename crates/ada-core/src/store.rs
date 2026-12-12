// Modified for FalseLight. See NOTICE for upstream attribution.
//! Plain-text persistence under the FalseLight roaming and local profile roots.

use std::collections::BTreeMap;
use std::fs;
use std::io;
use std::io::Write;
use std::os::windows::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::OnceLock;

static PROFILE: OnceLock<(PathBuf, PathBuf)> = OnceLock::new();
static WRITE_ID: AtomicU64 = AtomicU64::new(0);

#[cfg(test)]
thread_local! {
    static TEST_DATA_DIR: std::cell::RefCell<Option<PathBuf>> = const { std::cell::RefCell::new(None) };
}

/// Resolve both product-owned roots before constructing any pages.
pub fn init() -> io::Result<()> {
    if PROFILE.get().is_none() {
        let roots = (dir_from_env("APPDATA")?, dir_from_env("LOCALAPPDATA")?);
        let _ = PROFILE.set(roots);
    }
    Ok(())
}

fn dir_from_env(var: &str) -> io::Result<PathBuf> {
    let base = std::env::var_os(var)
        .map(PathBuf::from)
        .filter(|path| path.is_absolute())
        .ok_or_else(|| {
            io::Error::new(
                io::ErrorKind::NotFound,
                format!("{var} has no absolute path"),
            )
        })?;
    let dir = base.join("FalseLight");
    fs::create_dir_all(&dir)?;
    reject_reparse(&dir)?;
    Ok(dir)
}

fn reject_reparse(path: &Path) -> io::Result<()> {
    const REPARSE_POINT: u32 = 0x400;
    if fs::symlink_metadata(path)?.file_attributes() & REPARSE_POINT != 0 {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "FalseLight profile path is a reparse point",
        ));
    }
    Ok(())
}

/// Roaming data: settings, todo list, calendar events.
pub fn data_dir() -> PathBuf {
    #[cfg(test)]
    if let Some(dir) = TEST_DATA_DIR.with(|dir| dir.borrow().clone()) {
        return dir;
    }
    PROFILE
        .get()
        .expect("initialized FalseLight profile")
        .0
        .clone()
}

/// Machine-local data: caches and the shelf folder.
pub fn local_dir() -> PathBuf {
    PROFILE
        .get()
        .expect("initialized FalseLight profile")
        .1
        .clone()
}

pub fn read_text(name: &str) -> Option<String> {
    read_from(&data_dir(), name).ok()
}

pub fn read_local_text(name: &str) -> Option<String> {
    read_from(&local_dir(), name).ok()
}

fn read_from(dir: &Path, name: &str) -> io::Result<String> {
    let path = dir.join(name);
    reject_reparse(dir)?;
    reject_reparse(&path)?;
    fs::read_to_string(path)
}

/// Writes through a temporary file so a crash never leaves a half-written file.
pub fn write_text(name: &str, contents: &str) -> io::Result<()> {
    write_to(&data_dir(), name, contents)
}

pub fn write_local_text(name: &str, contents: &str) -> io::Result<()> {
    write_to(&local_dir(), name, contents)
}

fn write_to(dir: &Path, name: &str, contents: &str) -> io::Result<()> {
    let path = dir.join(name);
    reject_reparse(dir)?;
    match reject_reparse(&path) {
        Ok(()) => {}
        Err(err) if err.kind() == io::ErrorKind::NotFound => {}
        Err(err) => return Err(err),
    }
    let id = WRITE_ID.fetch_add(1, Ordering::Relaxed);
    let tmp = dir.join(format!(".falselight-{}-{id}.tmp", std::process::id()));
    let file = fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(&tmp)?;
    let result = (|| {
        let mut file = file;
        file.write_all(contents.as_bytes())?;
        file.sync_all()?;
        drop(file);
        fs::rename(&tmp, &path)
    })();
    if result.is_err() {
        let _ = fs::remove_file(&tmp);
    }
    result
}

/// Reads `key=value` lines; blank lines and lines starting with `#` are ignored.
pub fn read_kv(name: &str) -> BTreeMap<String, String> {
    try_read_kv(name).unwrap_or_default()
}

/// Reads `key=value` lines, treating only a missing file as empty.
pub fn try_read_kv(name: &str) -> io::Result<BTreeMap<String, String>> {
    let contents = match read_from(&data_dir(), name) {
        Ok(contents) => contents,
        Err(err) if err.kind() == io::ErrorKind::NotFound => return Ok(BTreeMap::new()),
        Err(err) => return Err(err),
    };
    Ok(contents
        .lines()
        .filter(|l| !l.trim().is_empty() && !l.starts_with('#'))
        .filter_map(|l| l.split_once('='))
        .map(|(k, v)| (k.trim().to_string(), v.trim().to_string()))
        .collect())
}

/// Updates `key=value` lines only after a successful read or when the file is missing.
pub fn update_kv(name: &str, f: impl FnOnce(&mut BTreeMap<String, String>)) -> io::Result<()> {
    let mut map = try_read_kv(name)?;
    f(&mut map);
    write_kv(name, &map)
}

pub fn write_kv(name: &str, map: &BTreeMap<String, String>) -> io::Result<()> {
    let body: String = map.iter().map(|(k, v)| format!("{k}={v}\n")).collect();
    write_text(name, &body)
}

pub fn read_lines(name: &str) -> Vec<String> {
    read_text(name)
        .unwrap_or_default()
        .lines()
        .map(str::to_string)
        .collect()
}

pub fn write_lines(name: &str, lines: &[String]) -> io::Result<()> {
    let mut body = lines.join("\n");
    body.push('\n');
    write_text(name, &body)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::{SystemTime, UNIX_EPOCH};

    const FILE: &str = "settings.txt";

    struct TestDataDir(PathBuf);

    impl TestDataDir {
        fn new(test: &str) -> Self {
            let stamp = SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .unwrap()
                .as_nanos();
            let dir = std::env::temp_dir().join(format!(
                "falselight-store-{}-{stamp}-{test}",
                std::process::id()
            ));
            fs::create_dir(&dir).unwrap();
            TEST_DATA_DIR.with(|slot| *slot.borrow_mut() = Some(dir.clone()));
            Self(dir)
        }
    }

    impl Drop for TestDataDir {
        fn drop(&mut self) {
            TEST_DATA_DIR.with(|slot| *slot.borrow_mut() = None);
            let _ = fs::remove_dir_all(&self.0);
        }
    }

    #[test]
    fn missing_file_is_empty() {
        let _dir = TestDataDir::new("missing");
        assert!(try_read_kv(FILE).unwrap().is_empty());
    }

    #[test]
    fn invalid_utf8_is_left_untouched() {
        let dir = TestDataDir::new("invalid");
        let path = dir.0.join(FILE);
        let contents = b"mascot=1\n\xff";
        fs::write(&path, contents).unwrap();

        assert_eq!(
            try_read_kv(FILE).unwrap_err().kind(),
            io::ErrorKind::InvalidData
        );
        let err = update_kv(FILE, |_| panic!("update ran after a failed read")).unwrap_err();
        assert_eq!(err.kind(), io::ErrorKind::InvalidData);
        assert_eq!(fs::read(path).unwrap(), contents);
    }

    #[test]
    fn update_keeps_other_keys() {
        let _dir = TestDataDir::new("update");
        write_text(FILE, "mascot=1\nminimal=0\n").unwrap();

        update_kv(FILE, |map| {
            map.insert("mascot".to_string(), "0".to_string());
        })
        .unwrap();

        let map = try_read_kv(FILE).unwrap();
        assert_eq!(map["mascot"], "0");
        assert_eq!(map["minimal"], "0");
    }
}
