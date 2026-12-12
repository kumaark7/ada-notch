<!-- Modified for FalseLight. See NOTICE for upstream attribution. -->
<p align="center"><img src="assets/icon/falselight_256.png" width="112" alt="FalseLight icon"></p>
<h1 align="center">FalseLight</h1>
<p align="center"><b>A free, open-source Dynamic Island for Windows 10 &amp; 11.</b><br>
Native Rust · ~800 KiB · 0 FPS when idle</p>

<p align="center">
  <a href="https://github.com/kumaark7/ada-notch/releases/latest"><img src="https://img.shields.io/github/v/release/kumaark7/ada-notch?color=e30a17&amp;label=release" alt="Latest release"></a>
  <a href="https://github.com/kumaark7/ada-notch/releases"><img src="https://img.shields.io/github/downloads/kumaark7/ada-notch/total?color=e30a17" alt="Downloads"></a>
  <a href="https://github.com/kumaark7/ada-notch/actions"><img src="https://img.shields.io/github/actions/workflow/status/kumaark7/ada-notch/ci.yml?branch=main&amp;label=build" alt="Build status"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/kumaark7/ada-notch?color=blue" alt="License"></a>
  <a href="#install"><img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?logo=windows&amp;logoColor=white" alt="Windows 10 | 11"></a>
  <a href="https://github.com/kumaark7/ada-notch/stargazers"><img src="https://img.shields.io/github/stars/kumaark7/ada-notch?style=social" alt="GitHub stars"></a>
</p>

<p align="center">
  <a href="https://github.com/kumaark7/ada-notch/releases/latest"><b>Download</b></a> ·
  <a href="https://kumaark7.github.io/ada-notch/">Website</a> ·
  <a href="#features">Features</a> ·
  <a href="#build-from-source">Build from source</a> ·
  <a href="#türkçe">Türkçe</a>
</p>

<p align="center"><img src="docs/assets/ada-demo.gif" width="860" alt="Upstream Ada Notch demo: the notch opens on hover, synced lyrics, focus timer, weather, CPU/RAM and the idle mascot"></p>

**FalseLight** places a small black pill at the top-center of your screen that smoothly expands into an interactive panel when you hover over it. Built directly on Win32, Direct2D, and DirectComposition via the `windows` crate, it ships as a single ~800 KiB executable with no runtime dependencies and suspends frame rendering when the notch is static. FalseLight is an independent fork of [Ada Notch](https://github.com/Yemresalcan/ada-notch) by Yunus Emre Salcan.

## Features

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/media.png" width="40" alt="Media and lyrics"><br>
      <b>Media &amp; lyrics</b><br>
      Now playing from any app via Windows media controls, play/pause/next controls, synced lyrics from <a href="https://lrclib.net">LRCLIB</a>, plus album art and animated audio bars in the collapsed notch.
    </td>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/shelf.png" width="40" alt="File shelf"><br>
      <b>File shelf</b><br>
      Drag files or links onto the notch to hold them temporarily, drag them back out later, or click to open.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/todo.png" width="40" alt="Todo"><br>
      <b>Todo</b><br>
      Quick checklist right at the top of your screen.
    </td>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/todo.png" width="40" alt="Calendar"><br>
      <b>Calendar</b><br>
      Local calendar for viewing and managing upcoming items.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/focus.png" width="40" alt="Focus timer"><br>
      <b>Focus timer</b><br>
      Pomodoro timer (25 / 5 / 15 min) with a live countdown in the collapsed notch.
    </td>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/weather.png" width="40" alt="Weather"><br>
      <b>Weather</b><br>
      Current conditions and short-term forecast using IP-based location and MET Norway data.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/system.png" width="40" alt="System monitor"><br>
      <b>System monitor</b><br>
      Live CPU and RAM usage rings with a 60-second CPU sparkline.
    </td>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/football.png" width="40" alt="Football"><br>
      <b>Football</b> <sub>new · next release</sub><br>
      Follow one team (Beşiktaş by default): crests, next match and last result; during a live match the score stays in the notch and goals, kick-off and full time pop up. Data: ESPN.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/notify.png" width="40" alt="Notifications"><br>
      <b>Notifications</b><br>
      Mirrors Windows notifications as brief animated "peeks".
    </td>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/mascot.png" width="40" alt="Idle mascot"><br>
      <b>Idle mascot</b><br>
      After 15 seconds of inactivity, FalseLight writes <i>"Merhaba"</i> in handwriting, reveals two happy eyes, and waves a 3D hand.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/system.png" width="40" alt="Claude usage"><br>
      <b>Claude usage</b><br>
      5-hour and weekly rate-limit rings for Claude Code (reads a local JSON file; see <a href="#claude-usage">Claude usage</a>).
    </td>
    <td width="50%" valign="top">
      <img src="docs/assets/icons/settings.png" width="40" alt="Settings"><br>
      <b>Settings</b><br>
      Turn any page on or off; minimal-notch mode shrinks the idle pill into an unobtrusive compact strip; tray menu for <i>Start with Windows</i>, mascot, minimal mode, and <i>Exit</i>.
    </td>
  </tr>
</table>

Every page can be turned on or off individually in **Settings**; disabled pages never start in the background.

- **Overview:** Colorful cards side by side for Media, System, Calendar, Claude usage, Football, Weather, Focus timer, Todo, and Reminders. Choose up to four cards and reorder them with the pencil button; Media and Focus cards include play/pause controls.
- **Background styles:** Choose Solid, Translucent, or Glass on first launch; change it later with the Overview palette button, in Settings, or from the tray menu.
- **Reminders:** Create reminders with natural language in English or Turkish, such as `in 10m`, `tomorrow 9:00`, `daily`, `10dk`, or `her gün`.
- **Clipboard history:** Browse the last 30 copied texts and click one to copy it again. Enable this feature in Settings.
- **Game downloads:** Track Steam downloads and updates, including progress, speed, and time left.
- **Camera & mic:** See which apps are using your camera or microphone.
- **Weather:** 3D icons, severe weather alerts, condition-tinted colors, and animated summaries for rain, snow, and thunder.
- **More controls:** Hide the notch from screen sharing by default, choose its monitor, show an optional desktop clock, switch pages with Ctrl+Tab, use Ctrl+V/Ctrl+C in text fields, and receive update notifications.

### Screenshots

<p align="center"><img src="docs/screenshot.png" width="860" alt="Upstream Ada Notch panels: Focus, System, Claude, and Settings"></p>

## Install

Download `FalseLight-Setup-x.y.z.exe` from the [Releases](https://github.com/kumaark7/ada-notch/releases) page and run it — no admin rights needed; installs to `%LOCALAPPDATA%\Programs\FalseLight`. The portable release archive includes `FalseLight.exe`, `LICENSE`, and `NOTICE`. Uninstall retains the FalseLight profile.

**Requirements:** Windows 10 (version 1903 or newer) or Windows 11, 64-bit (x64).

> [!NOTE]
> **Why does my browser or Windows warn about the download?**
>
> - **Open-source builds:** FalseLight is open source, and release files are built directly from this repository by [GitHub Actions](https://github.com/kumaark7/ada-notch/actions).
> - **Why it happens:** The executable is not code-signed yet and is new, so browsers (Chrome/Edge *"uncommon download"*) and Microsoft Defender SmartScreen (*"Windows protected your PC"*) warn about files they have not seen often. It is a reputation warning, not a virus detection. Code signing for the project is planned.
> - **How to proceed:** In the browser choose **Keep** / **Keep anyway**; in SmartScreen click **More info → Run anyway**.
> - **How to verify the file:** Every release includes `SHA256SUMS.txt`. Run the command below in PowerShell and compare the output with the value in that file (you can also scan the file on [VirusTotal](https://www.virustotal.com)):
>
> ```powershell
> Get-FileHash .\FalseLight-Setup-<version>.exe -Algorithm SHA256
> ```

## Usage

- **Expand / collapse:** Hover your cursor over the notch at the top-center of the screen to open the Overview; move away to collapse it.
- **Overview cards:** Click the pencil button to edit cards and the palette button to change the background.
- **Switch pages:** Use the mouse wheel, click the left/right arrows or page dots, or press Ctrl+Tab / Ctrl+Shift+Tab while hovering over the notch.
- **Tray menu:** Right-click the FalseLight icon in the system tray to toggle *Start with Windows*, choose *Notch monitor* and *Background*, access other options, or exit. Automatic update checks are disabled until the FalseLight release channel is configured.
- **Toggle features:** Open the **Settings** page (always the last page) to turn individual pages on or off. Disabled pages are not started in the background.
- **Data location:** Settings, todos, and calendar entries are stored as plain text in `%APPDATA%\FalseLight` (caches and shelf files live in `%LOCALAPPDATA%\FalseLight`).

## Configuration

Settings live in `%APPDATA%\FalseLight\settings.txt` (plain text, one `key=value` per line):

In the Settings page, click **Performance profile** to cycle between Eco, Balanced, and Full.

- **Eco** keeps Media, Notifications, Todo, Calendar, Focus, and Reminders available. It defaults to a static notch while idle and fetches lyrics when you open them.
- **Balanced** defaults to the common productivity and system pages, with slower fallback media polling.
- **Full** enables all integration pages and full background system sampling. Clipboard history remains opt-in.

| Key | Description |
| --- | --- |
| `performance_profile` | `eco`, `balanced` (default), or `full` |
| `feature.<id>` | `1` enables a specific feature and `0` disables it, across all profiles |
| `disabled` | Previous-format explicit page selection, kept until you choose a profile. Explicit deviations are converted to individual overrides. |
| `mascot` | `0` turns the idle mascot off |
| `minimal` | `1` enables minimal-notch mode |
| `overview_cards` | Comma-separated page IDs shown on the Overview, in order (max 4; default `media,system,calendar,claude`) |
| `background` | `solid`, `translucent`, or `glass` (expanded notch background) |
| `nocapture` | `0` shows the notch in screen shares/recordings (default hidden) |
| `desktopclock` | `1` shows the desktop clock |
| `monitor` | Device name of the monitor that shows the notch (e.g. `\\.\DISPLAY2`; set from the tray menu) |
| `updates` | Reserved. Automatic update checks are disabled. |
| `football_team` | ESPN team ID (default `1895` = Beşiktaş) |
| `football_keep_open` | `0` = don't keep the notch open during a live match |
| `claude_usage_file` | Path to the Claude usage JSON file |

### Claude usage

The **Claude usage** page displays your remaining 5-hour and weekly Claude Code rate limits as progress rings.

FalseLight reads the usage JSON from the first configured path among:

1. The `FALSELIGHT_CLAUDE_USAGE_FILE` environment variable
2. The `claude_usage_file` key in `%APPDATA%\FalseLight\settings.txt`
3. `%APPDATA%\FalseLight\claude-usage.json` (default)

Expected JSON format:

```json
{"rate_limits":{"five_hour":{"used_percentage":13,"resets_at":1793130600},"seven_day":{"used_percentage":91,"resets_at":1793134800}},"model":"Opus","ts":1793114906104}
```

For example, a Claude Code status-line script can write this file directly from its `rate_limits` input on each update. If you don't use Claude Code, you can turn the page off in **Settings**.

## Privacy

Everything stays local in `%APPDATA%\FalseLight` (and `%LOCALAPPDATA%\FalseLight` for caches and shelf items). FalseLight sends no analytics. The HTTPS requests below use a 10-second deadline and a 2 MiB response limit:

- **Weather** — MET Norway forecast data, location by IP
- **Media & lyrics** — Synced lyrics from [LRCLIB](https://lrclib.net)
- **Football** — Match schedules, live scores, and crests from ESPN
- **Update check** — Disabled until the fork's release channel is configured.
- **Clipboard history** — Opt-in from Settings. Stored as plain text in `%LOCALAPPDATA%\FalseLight\clipboard.txt`. FalseLight honors Windows' clipboard history exclusion marker when the source application sets it.

## Build from source

1. Install [Rust](https://rustup.rs/) via `rustup` (both the `msvc` and `gnu` toolchains work).
2. Run in development mode:
   ```powershell
   cargo run
   ```
3. Build an optimized release binary:
   ```powershell
   cargo build --release --locked
   ```
4. Build the release executable with the embedded application icon (requires Python for `tools/set_icon.py`; writes `dist/FalseLight.exe`):
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools/build-release.ps1
   ```
5. Build the installer (requires [Inno Setup 6](https://jrsoftware.org/isinfo.php) or newer):
   ```powershell
   $env:FALSELIGHT_VERSION = '0.2.0'  # Match Cargo.toml
   iscc installer/falselight.iss
   ```

### Project layout

| Path | Description |
| --- | --- |
| `src/shell.rs` | Window, spring animations, Overview layout and card editor, background styles, input, and tray menu |
| `src/update.rs` | Update check against GitHub releases |
| `src/desktop_clock.rs` | Optional desktop clock window |
| `src/mascot.rs` | Idle *"Merhaba"* handwriting animation, eyes, and 3D waving hand |
| `src/notch_theme.rs` | Notch geometry and sizes |
| `crates/ada-core/src/gfx.rs` | Direct3D 11 / Direct2D / DirectComposition renderer and `DrawCtx` drawing API |
| `crates/ada-core/src/pages/*` | Feature pages, one file each (including Overview cards via `card_accent` / `draw_card`) |
| `crates/ada-core/src/worker.rs` | Background worker threads, UI thread `Waker`, and peek queue |
| `crates/ada-core/src/http.rs` | Bounded HTTPS requests over WinRT HttpClient |
| `crates/ada-core/src/store.rs` | Plain-text settings and data persistence; settings are never overwritten after a failed read |
| `crates/ada-core/src/clipboard.rs` | Clipboard helpers |
| `crates/ada-core/src/theme.rs` | Shared colors |
| `crates/ada-core/assets/weather/` | 3D weather icons (Microsoft Fluent Emoji, MIT) |
| `assets/` | Application icons and mascot artwork |
| `tools/` | Release packaging (`build-release.ps1`) and icon embedding (`set_icon.py`) |
| `installer/` | Inno Setup 6+ installer script (`falselight.iss`) |

## Contributing

Contributions, bug reports, and ideas are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

## License

- **License:** Apache-2.0 — see [LICENSE](LICENSE).
- **Credits & third-party notices:** see [NOTICE](NOTICE).
- Some features were inspired by the Apache-2.0 community forks [Hilquiades/ada-notch](https://github.com/Hilquiades/ada-notch) and [antoniopotenza19/NotchLite](https://github.com/antoniopotenza19/NotchLite); thanks to their authors. See [NOTICE](NOTICE).

If FalseLight is useful to you, a ⭐ on GitHub helps others find it.

## Türkçe

<details><summary><b>Türkçe README'yi göster</b></summary>

Windows 10 ve 11 için Rust ile yazılmış, hafif ve yerel "Dynamic Island" tarzı ekran çentiği (notch).

**FalseLight**, ekranın üst-orta kısmında duran ve fareyle üzerine gelindiğinde etkileşimli bir panele dönüşen küçük siyah bir kapsüldür. `windows` küfesi (crate) üzerinden doğrudan Win32, Direct2D ve DirectComposition ile geliştirilmiştir; çalışma zamanı bağımlılığı olmayan tek bir ~800 KiB `.exe` dosyasıdır ve boşta 0 FPS ile neredeyse sıfır işlemci kullanır. FalseLight, Yunus Emre Salcan tarafından geliştirilen [Ada Notch](https://github.com/Yemresalcan/ada-notch) projesinin bağımsız bir çatallamasıdır.

### Özellikler

Her sayfa **Settings** (Ayarlar) sayfasından ayrı ayrı açılıp kapatılabilir; devre dışı bırakılan sayfalar arka planda başlatılmaz:

- **Medya ve şarkı sözleri (Media & lyrics)** — Windows medya kontrolleri üzerinden çalan herhangi bir uygulamayı gösterir; oynat/duraklat/sonraki tuşları, [LRCLIB](https://lrclib.net) üzerinden senkronize şarkı sözleri ve kapalı çentikte albüm kapağı ile hareketli ses çubukları sunar.
- **Dosya rafı (File shelf)** — Dosya veya bağlantıları çentiğe sürükleyip bırakın, daha sonra dışarı sürükleyin ya da tıklayarak açın.
- **Yapılacaklar (Todo)** — Ekranın tepesinde hızlı görev listesi.
- **Takvim (Calendar)** — Yerel takvim görünümü ve etkinlik takibi.
- **Odaklanma sayacı (Focus timer)** — Kapalı çentikte geri sayım gösteren Pomodoro sayacı (25 / 5 / 15 dk).
- **Hava durumu (Weather)** — IP tabanlı konum ve MET Norway verileriyle anlık hava durumu ve saatlik tahmin.
- **Sistem izleyici (System monitor)** — Canlı CPU ve RAM kullanım halkaları ile 60 saniyelik CPU grafiği (sparkline).
- **Futbol (Football)** — Tek bir takımı takip edin (varsayılan Beşiktaş): takım armaları, sıradaki maç ve son sonuç; canlı maç sırasında skor çentikte kalır ve gol, başlama vuruşu ile maç sonu bildirim olarak açılır. Veri: ESPN.
- **Claude kullanımı (Claude usage)** — Claude Code için 5 saatlik ve haftalık kullanım limitlerini halkalar halinde gösterir (yerel bir JSON dosyasını okur; bkz. [Claude Kullanımı](#claude-kullanımı)).
- **Bildirimler (Notifications)** — Windows bildirimlerini kısa animasyonlu "peek" önizlemeleri olarak yansıtır.
- **Ayarlar (Settings)** — Sayfaları ve çentik davranışını istediğiniz zaman açıp kapatın.

Ek olarak:

- **Boşta maskotu** — 15 saniye hareketsizlikten sonra el yazısıyla *"Merhaba"* yazar, iki mutlu göz belirir ve 3B bir el sallar.
- **Minimal çentik modu** — Boştayken çentiği daha küçük ve sade bir kapsüle dönüştürür.
- **Sistem tepsisi menüsü** — *Windows ile başlat (Start with Windows)*, maskot, minimal mod ve *Çıkış (Exit)* seçeneklerine hızlı erişim sağlar.

- **Overview:** Media, System, Calendar, Claude usage, Football, Weather, Focus timer, Todo ve Reminders kartlarını yan yana gösterir. Kalem düğmesiyle en fazla dört kart seçip sıralayabilirsin; Media ve Focus kartlarında oynat/duraklat kontrolleri bulunur.
- **Arka plan stilleri:** İlk açılışta Solid, Translucent veya Glass seç; daha sonra Overview palet düğmesinden, Settings'ten ya da tepsi menüsünden değiştir.
- **Hatırlatıcılar:** `in 10m`, `tomorrow 9:00`, `daily`, `10dk`, `yarın 9:00` veya `her gün` gibi doğal ifadelerle hatırlatıcı oluştur.
- **Pano geçmişi:** Kopyalanan son 30 metni görüntüle ve yeniden kopyalamak için tıkla; parola yöneticilerinin içeriği kaydedilmez.
- **Oyun indirmeleri:** Steam indirme ve güncellemelerinin ilerlemesini, hızını ve kalan süresini takip et.
- **Kamera ve mikrofon:** Kamera veya mikrofonunu hangi uygulamaların kullandığını gör.
- **Hava durumu:** 3D simgeler, ciddi hava uyarıları, koşula göre renklendirme ve yağmur, kar ile gök gürültüsü için animasyonlu özet.
- **Ek kontroller:** Ekran paylaşımında gizleme varsayılan olarak açıktır; monitör seçimi, isteğe bağlı masaüstü saati, Ctrl+Tab ile sayfa geçişi, metin alanlarında Ctrl+V/Ctrl+C ve güncelleme bildirimleri.

### İndirme ve Kurulum

[Releases](https://github.com/kumaark7/ada-notch/releases) sayfasından `FalseLight-Setup-x.y.z.exe` dosyasını indirip çalıştırın (yönetici izni gerekmez; `%LOCALAPPDATA%\Programs\FalseLight` dizinine kurulur). Kurulumsuz kullanmak isteyenler için taşınabilir `FalseLight.exe` dosyası da sürümlere eklenmiştir.

#### Gereksinimler

- Windows 10 (sürüm 1903 veya üzeri) ya da Windows 11
- 64-bit (x64)

### İndirirken tarayıcı veya Windows neden uyarı veriyor?

- **Açık kaynak derlemeler:** FalseLight açık kaynaklıdır ve sürüm dosyaları doğrudan bu depodan [GitHub Actions](https://github.com/kumaark7/ada-notch/actions) tarafından derlenir.
- **Uyarının nedeni:** Çalıştırılabilir dosya henüz kod imzalı değildir ve yenidir; bu nedenle tarayıcılar (Chrome/Edge "yaygın olarak indirilmiyor" / "uncommon download") ve Microsoft Defender SmartScreen ("Windows kişisel bilgisayarınızı korudu" / "Windows protected your PC") sık görülmemiş dosyalar için uyarı gösterir. Bu bir virüs tespiti değil, itibar (reputation) uyarısıdır. Proje için kod imzalama planlanmaktadır.
- **Nasıl devam edilir:** Tarayıcıda **Sakla** / **Yine de sakla** (*Keep* / *Keep anyway*) seçeneğini seçin; SmartScreen ekranında **Ek bilgi → Yine de çalıştır** (*More info → Run anyway*) düğmesine tıklayın.
- **Dosyayı doğrulama:** Her sürümde `SHA256SUMS.txt` dosyası bulunur; PowerShell'de `Get-FileHash .\FalseLight-Setup-<version>.exe -Algorithm SHA256` komutunu çalıştırıp sonucu bu dosyadaki değerle karşılaştırın.
- **İsteğe bağlı tarama:** Dilerseniz dosyayı [VirusTotal](https://www.virustotal.com) üzerinde de taratabilirsiniz.

### Kullanım

- **Açma / kapatma:** Overview sayfasını açmak için fareyi ekranın üst-ortasındaki çentiğin üzerine getirin; uzaklaştırdığınızda kapanır.
- **Overview kartları:** Kartları düzenlemek için kalem, arka planı değiştirmek için palet düğmesine tıklayın.
- **Sayfa değiştirme:** Fare tekerleğini kullanın, sol/sağ oklara veya sayfa noktalarına tıklayın ya da çentiğin üzerindeyken Ctrl+Tab / Ctrl+Shift+Tab tuşlarına basın.
- **Tepsi menüsü:** Sistem tepsisindeki FalseLight simgesine sağ tıklayarak *Notch monitor* ve *Background* seçeneklerini, diğer ayarları veya çıkışı açın. FalseLight sürüm kanalı yapılandırılana kadar otomatik güncelleme denetimi kapalıdır.
- **Özellikleri açıp kapatma:** Her zaman en sonda yer alan **Settings** sayfasından istediğiniz sayfayı etkinleştirin veya devre dışı bırakın.
- **Veri dizini:** Ayarlar ve kullanıcı verileri `%APPDATA%\FalseLight` altında (önbellek ve dosya rafı öğeleri `%LOCALAPPDATA%\FalseLight` altında) saklanır.

### Yapılandırma

Ayarlar `%APPDATA%\FalseLight\settings.txt` dosyasında düz metin olarak saklanır (her satırda bir `anahtar=değer`):

| Anahtar | Açıklama |
| --- | --- |
| `disabled` | Kapatılacak sayfa kimlikleri (virgülle ayrılmış): `media`, `shelf`, `todo`, `clipboard`, `calendar`, `focus`, `reminders`, `weather`, `football`, `system`, `claude`, `notifications`, `privacy`, `games` |
| `mascot` | `0` boşta maskotunu kapatır |
| `minimal` | `1` minimal çentik modunu açar |
| `overview_cards` | Overview'de gösterilen sayfa kimlikleri, virgülle ayrılmış ve sıralı (en fazla 4; varsayılan `media,system,calendar,claude`) |
| `background` | `solid`, `translucent` veya `glass` (genişletilmiş çentik arka planı) |
| `nocapture` | `0` çentiği ekran paylaşımı/kayıtlarında gösterir (varsayılan gizli) |
| `desktopclock` | `1` masaüstü saatini gösterir |
| `monitor` | Çentiğin gösterileceği monitörün cihaz adı (örn. `\\.\DISPLAY2`; tepsi menüsünden ayarlanır) |
| `updates` | Ayrılmış ayar. Otomatik güncelleme denetimi kapalıdır. |
| `football_team` | ESPN takım kimliği (varsayılan `1895` = Beşiktaş) |
| `football_keep_open` | `0` = canlı maç sırasında çentiği açık tutma |
| `claude_usage_file` | Claude kullanım JSON dosyasının yolu |

### Claude Kullanımı

**Claude usage** sayfası, Claude Code'un 5 saatlik ve haftalık kalan kullanım haklarını halka göstergeler olarak sunar.

FalseLight, aşağıdaki yollardan tanımlı olan ilk JSON dosyasını okur:

1. `FALSELIGHT_CLAUDE_USAGE_FILE` ortam değişkeni
2. `%APPDATA%\FalseLight\settings.txt` içindeki `claude_usage_file` anahtarı
3. `%APPDATA%\FalseLight\claude-usage.json` (varsayılan)

Beklenen JSON biçimi:

```json
{"rate_limits":{"five_hour":{"used_percentage":13,"resets_at":1793130600},"seven_day":{"used_percentage":91,"resets_at":1793134800}},"model":"Opus","ts":1793114906104}
```

Örneğin bir Claude Code durum çubuğu (status-line) betiği, kendisine gelen `rate_limits` girdisini doğrudan bu dosyaya yazabilir. Claude Code kullanmıyorsanız bu sayfayı **Settings** altından kapatabilirsiniz.

### Gizlilik

Tüm veriler yerel olarak `%APPDATA%\FalseLight` (önbellek ve dosya rafı öğeleri `%LOCALAPPDATA%\FalseLight`) altında tutulur; telemetri toplanmaz. Ağ istekleri yalnızca etkinleştirilmiş özellikler için yapılır: hava durumu (MET Norway, IP ile konum), şarkı sözleri ([LRCLIB](https://lrclib.net)), futbol (ESPN) ve güncelleme denetimi.

- **Güncelleme denetimi** — FalseLight sürüm kanalı yapılandırılana kadar kapalıdır.
- **Pano geçmişi** — Varsayılan olarak kapalıdır. Etkinleştirildiğinde `%LOCALAPPDATA%\FalseLight\clipboard.txt` içinde düz metin olarak saklanır; parola yöneticileri tarafından özel olarak işaretlenen içerik kaydedilmez.

### Kaynaktan Derleme

1. `rustup` ile [Rust](https://rustup.rs/) kurun (`msvc` ve `gnu` araç zincirlerinin ikisiyle de derlenir).
2. Geliştirme modunda çalıştırın:
   ```powershell
   cargo run
   ```
3. Sürüm (release) derlemesi alın:
   ```powershell
   cargo build --release --locked
   ```
4. Uygulama simgesi gömülü sürüm çıktısını üretin (`tools/set_icon.py` için Python gerekir; çıktıyı `dist/FalseLight.exe` olarak yazar):
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools/build-release.ps1
   ```
5. Kurulum paketini oluşturun ([Inno Setup 6](https://jrsoftware.org/isinfo.php) veya üzeri gerekir):
   ```powershell
   $env:FALSELIGHT_VERSION = '0.2.0'  # Match Cargo.toml
   iscc installer/falselight.iss
   ```

#### Proje Yapısı

| Yol | Açıklama |
| --- | --- |
| `src/shell.rs` | Pencere, yay animasyonları, Overview düzeni ve kart düzenleyici, arka plan stilleri, girdi ve tepsi menüsü |
| `src/update.rs` | GitHub sürümlerine karşı güncelleme denetimi |
| `src/desktop_clock.rs` | İsteğe bağlı masaüstü saat penceresi |
| `src/mascot.rs` | Boşta *"Merhaba"* el yazısı animasyonu, gözler ve 3B el sallama |
| `src/notch_theme.rs` | Çentik geometrisi ve boyutları |
| `crates/ada-core/src/gfx.rs` | Direct3D 11 / Direct2D / DirectComposition çizim motoru ve `DrawCtx` API'si |
| `crates/ada-core/src/pages/*` | Özellik sayfaları, her sayfa için ayrı dosya (Overview kartları için `card_accent` / `draw_card` dahil) |
| `crates/ada-core/src/worker.rs` | Arka plan iş parçacıkları, arayüz `Waker` köprüsü ve "peek" kuyruğu |
| `crates/ada-core/src/http.rs` | WinRT HttpClient üzerinden bloklayan HTTP GET istemcisi (metin ve bayt) |
| `crates/ada-core/src/store.rs` | Düz metin ayar ve veri kalıcılığı; başarısız okumadan sonra ayarlar asla üzerine yazılmaz |
| `crates/ada-core/src/clipboard.rs` | Pano yardımcıları |
| `crates/ada-core/src/theme.rs` | Paylaşılan renkler |
| `crates/ada-core/assets/weather/` | 3D hava durumu simgeleri (Microsoft Fluent Emoji, MIT) |
| `assets/` | Uygulama simgeleri ve maskot görselleri |
| `tools/` | Sürüm derleme (`build-release.ps1`) ve simge gömme (`set_icon.py`) betikleri |
| `installer/` | Inno Setup 6+ kurulum betiği (`falselight.iss`) |

### Katkıda Bulunma

Katkılarınızı, hata bildirimlerinizi ve önerilerinizi bekliyoruz! Bir pull request açmadan önce lütfen [CONTRIBUTING.md](CONTRIBUTING.md) dosyasını inceleyin.

### Lisans ve Teşekkürler

- **Lisans:** Apache-2.0 — ayrıntılar için [LICENSE](LICENSE) dosyasına bakın.
- **Üçüncü taraf bildirimleri ve veri kaynakları:** [NOTICE](NOTICE) dosyasına bakın.
- Bazı özelliklere Apache-2.0 lisanslı topluluk çatalları [Hilquiades/ada-notch](https://github.com/Hilquiades/ada-notch) ve [antoniopotenza19/NotchLite](https://github.com/antoniopotenza19/NotchLite) ilham verdi; katkıları için teşekkürler. Ayrıntılar [NOTICE](NOTICE) dosyasında.

</details>
