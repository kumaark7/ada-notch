// Modified for FalseLight. See NOTICE for upstream attribution.
//! Bounded HTTPS over WinRT. Call from an MTA worker.

use std::time::{Duration, Instant};

use windows::core::{Error, Result, HSTRING};
use windows::Foundation::Uri;
use windows::Storage::Streams::{DataReader, InputStreamOptions};
use windows::Web::Http::Filters::{HttpBaseProtocolFilter, HttpCookieUsageBehavior};
use windows::Web::Http::{HttpClient, HttpCompletionOption};
use windows::Win32::Foundation::{E_ABORT, E_INVALIDARG};

use crate::worker;

const JSON_LIMIT: usize = 2 * 1024 * 1024;
const IMAGE_LIMIT: usize = 2 * 1024 * 1024;
const CHUNK_SIZE: usize = 16 * 1024;
const REQUEST_TIMEOUT: Duration = Duration::from_secs(10);

pub fn get_bytes(url: &str) -> std::result::Result<Vec<u8>, String> {
    fetch(url, IMAGE_LIMIT).map_err(|e| e.message())
}

fn fetch(url: &str, max_bytes: usize) -> Result<Vec<u8>> {
    if worker::stopping() {
        return Err(Error::new(E_ABORT, "FalseLight is shutting down"));
    }
    let uri = Uri::CreateUri(&HSTRING::from(url))?;
    if uri.SchemeName()?.to_string_lossy() != "https" {
        return Err(Error::new(E_INVALIDARG, "FalseLight requires HTTPS"));
    }

    let filter = HttpBaseProtocolFilter::new()?;
    filter.SetAllowAutoRedirect(false)?;
    filter.SetAllowUI(false)?;
    filter.SetCookieUsageBehavior(HttpCookieUsageBehavior::NoCookies)?;
    let client = HttpClient::Create(&filter)?;
    client
        .DefaultRequestHeaders()?
        .UserAgent()?
        .TryParseAdd(&HSTRING::from(concat!(
            "FalseLight/",
            env!("CARGO_PKG_VERSION"),
            " (Windows; https://github.com/kumaark7/ada-notch)"
        )))?;

    let deadline = Instant::now() + REQUEST_TIMEOUT;
    let response = worker::wait_progress(
        client.GetWithOptionAsync(&uri, HttpCompletionOption::ResponseHeadersRead)?,
        deadline,
    )?;
    response.EnsureSuccessStatusCode()?;
    let content = response.Content()?;
    let stream = worker::wait_progress(content.ReadAsInputStreamAsync()?, deadline)?;
    let reader = DataReader::CreateDataReader(&stream)?;
    reader.SetInputStreamOptions(InputStreamOptions::Partial)?;

    let mut bytes = Vec::new();
    loop {
        let next = (max_bytes - bytes.len() + 1).min(CHUNK_SIZE);
        let loaded = worker::wait_load(reader.LoadAsync(next as u32)?, deadline)? as usize;
        if loaded == 0 {
            return Ok(bytes);
        }
        if loaded > max_bytes - bytes.len() {
            return Err(Error::new(
                E_INVALIDARG,
                "FalseLight response size limit exceeded",
            ));
        }
        let offset = bytes.len();
        bytes.resize(offset + loaded, 0);
        reader.ReadBytes(&mut bytes[offset..])?;
    }
}

pub fn get_json(url: &str) -> std::result::Result<serde_json::Value, String> {
    let body = fetch(url, JSON_LIMIT).map_err(|e| e.message())?;
    serde_json::from_slice(&body).map_err(|e| e.to_string())
}

/// Percent-encodes a query parameter value.
pub fn encode(value: &str) -> String {
    let mut out = String::with_capacity(value.len());
    for b in value.bytes() {
        match b {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => {
                out.push(b as char)
            }
            _ => out.push_str(&format!("%{b:02X}")),
        }
    }
    out
}
