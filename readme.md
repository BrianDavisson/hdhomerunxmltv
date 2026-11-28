# HDHomeRun XMLTV URL Generator

This repository contains small scripts that discover an HDHomeRun tuner on your
local network, read its `DeviceAuth` value, print the corresponding
HDHomeRun XMLTV guide URL, and download the guide as `xmltv.xml` beside the
script. The URL points to SiliconDust's XMLTV service:

```text
https://api.hdhomerun.com/api/xmltv?DeviceAuth=<DeviceAuth>
```

Use the URL or downloaded file as **program guide data** in Jellyfin or Plex.
It supplies TV listings, not live TV streams, and does not add a tuner or run a
web server. Configure the HDHomeRun as a tuner separately.

## Requirements

- An HDHomeRun device configured and reachable on your local network.
- Run the discovery script on a computer that can access the device's
  `discover.json` endpoint.
- An internet connection from the computer running the script to
  `https://api.hdhomerun.com`. The media server also needs internet access to
  that address if configured to use the URL rather than the downloaded file.
- Write access to the script directory. Both scripts require elevated
  privileges and modify a hosts file as described below.

The scripts use `http://hdhomerun.local/discover.json` by default. Set
`HDHOMERUN_DISCOVER_URL` to the device's discovery URL if that hostname does
not resolve.

## Generate the XMLTV URL and download the guide

Run one of the scripts from this repository's directory:

### Bash

`hdhomerunXMLTV.sh` requires Bash, `curl`, and standard shell utilities
including `grep`, `sed`, `head`, `cut`, `mktemp`, `chmod`, and `mv`. It does
not require Python. To schedule it, you also need a cron service and the
`crontab` command.

On Debian or Ubuntu, install `curl` and cron:

```bash
sudo apt update
sudo apt install curl cron
sudo systemctl enable --now cron
```

On Fedora or other systems using `dnf`, install `curl` and Cronie:

```bash
sudo dnf install curl cronie
sudo systemctl enable --now crond
```

The service commands above apply to systems using systemd. On other systems,
install and start cron using your platform's package manager and service
manager. Check that the commands are available:

```bash
curl --version
crontab -l
```

`crontab -l` may report that no crontab exists yet; that is normal before
creating one. Cron is optional if you run the script manually.

**Review the script before running it.** It currently requires root and
attempts to edit a hosts file. The definitions for `TARGET_IP` and
`HOSTS_FILE` are commented out; they must be supplied or configured for your
system. `HOSTNAME` is set in the script. If `HOSTS_FILE` is not set, the
hosts-file operation fails, but the script can continue to discovery. Setting
`HDHOMERUN_DISCOVER_URL` does not bypass the hosts-file operation. Do not
run it against a hosts file you are not prepared to modify.

The Bash script extracts `DeviceAuth` using a text pattern, not a JSON parser;
discovery responses with different JSON formatting may not match.

### Windows PowerShell

The PowerShell script requires Windows PowerShell 5.0 or later and an
administrator PowerShell session. It updates the Windows hosts file before
discovering the device. Set `HDHOMERUN_TARGET_IP` to the tuner's IP address,
then run the script:

```powershell
$env:HDHOMERUN_TARGET_IP = "192.168.1.50"
.\hdhomerunXMLTV.ps1
```

The hostname defaults to `hdhomerun.local`; set `HDHOMERUN_HOSTNAME` to use
a different hostname. The hosts file defaults to
`%SystemRoot%\System32\drivers\etc\hosts`; set `HDHOMERUN_HOSTS_FILE` to
use a different existing file. The script refuses to alter duplicate entries or
entries shared with other hostnames. Hosts-file failures stop the script
before discovery. If you change the hostname, also set the discovery URL to
that hostname or the tuner's IP address.

To use a different discovery address, set the override as well:

```powershell
$env:HDHOMERUN_DISCOVER_URL = "http://192.168.1.50/discover.json"
.\hdhomerunXMLTV.ps1
```

If PowerShell prevents running the script due to the current execution policy,
you can run it for this invocation without changing the persistent policy:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\hdhomerunXMLTV.ps1
```

Each script prints the generated URL and downloads the XMLTV feed to
`xmltv.xml` in the script's directory, regardless of the current working
directory. A successful download replaces the previous file; if the request
fails or returns an empty response, the previous file is retained. The scripts
do not validate the contents as XMLTV. Copy the URL if you want to configure
your media server to fetch the feed directly.

### Update automatically every four hours with cron

The Bash script's hosts-file operation runs on **every invocation**, including
cron runs. Review and configure it first, run it manually, and confirm the
result before scheduling it. Cron must run it as root, supply the required
hosts-file variables, and have the script's dependencies in its `PATH`.

After that, an entry in root's crontab can use this schedule and command
template. Replace the path and supply the configured variables in the
crontab's environment:

```cron
0 */4 * * * /bin/bash "/absolute/path/to/hdhomerunXMLTV.sh" >/dev/null
```

The schedule runs at minute 0 every four hours. Standard output is discarded
so the URL is not included in cron output; errors go to cron's configured
error output or mail.

Cron refreshes the file, not the Jellyfin or Plex guide itself. Configure the
media server to use the local file and refresh its guide separately; its
account or container must be able to read the file. Cron does not schedule the
Windows PowerShell script.

## Add the feed to Jellyfin

The XMLTV URL adds guide listings only. Jellyfin still needs to discover or be
configured with the HDHomeRun tuner.

1. Sign in to the Jellyfin Web client as an administrator.
2. Open **Dashboard → Live TV**.
3. Under **Tuner Devices**, click **+** and add or detect your HDHomeRun. Save
   the tuner if you have not already configured it.
4. In the **TV Guide Data Providers** section, click **+**.
5. Select **XMLTV** as the provider.
6. Enter a recognizable name and paste the complete generated XMLTV URL or the
   absolute path to `xmltv.xml` into the provider's file/URL field. For a local
   file, use a path accessible from the Jellyfin server or container. Save the
   provider.
7. Let Jellyfin download the guide data. In **Live TV**, use the provider's
   **Map Channels** action to match the XMLTV listings to the channels from
   your tuner.
8. Open the **Live TV** guide and check that channel names and program times
   appear. If the guide is empty or channels do not match, review the provider
   status and channel mapping in the Dashboard.

For Jellyfin in Docker, the official setup guide notes that HDHomeRun discovery
may require host networking because the device uses a changing UDP port.

## Add the feed to Plex

Plex accepts an XMLTV source while setting up a DVR. Its documented setup flow
does not provide a way to replace the guide on an already configured DVR; to
switch an existing DVR to this feed, remove that DVR and set it up again.

1. Sign in to the **Plex Web App** and open **Settings → Live TV & DVR** for
   your Plex Media Server.
2. Click **DVR Setup**. If a DVR is already configured and you want to use this
   XMLTV feed instead of its current guide, remove the existing DVR first, then
   start a fresh setup.
3. Select the detected HDHomeRun tuner and choose **Setup Device** (or the
   equivalent continue/setup action shown by your Plex version).
4. Follow the prompts for signal type and tuner/channel scan. Select a country
   as required by the wizard; when you use a custom XMLTV source, Plex's guide
   article says the country choice does not determine the XMLTV data.
5. On the guide selection screen, choose **Have an XMLTV program guide on your
   server? Click here to use that instead**.
6. Select the language, enter the complete generated URL or the absolute path
   to `xmltv.xml` in the XMLTV filepath/URL field, and enter a guide name. A
   local path must be accessible from the Plex server or container.
7. Continue to channel mapping. Match the XMLTV listings to the HDHomeRun
   channels, and disable any channels you do not want in the guide.
8. Finish setup and allow Plex to download the guide. Check **Live TV** in Plex
   to confirm that the listings appear.

Plex DVR recording requires an active Plex Pass. Check Plex's current
requirements for watching Live TV and using DVR in your account and region.

## Troubleshooting

- **The script cannot retrieve `discover.json`:** Confirm the computer running
  the script is on the same network as the HDHomeRun and that its discovery
  URL is reachable. Try the device's IP address with the discovery override if
  `hdhomerun.local` does not resolve.
- **The script cannot find `DeviceAuth`:** Confirm the discovery response is
  valid and belongs to your HDHomeRun device.
- **The guide download fails:** Confirm the computer has internet access, can
  reach `https://api.hdhomerun.com`, and can write to the script directory.
  The previous guide is retained on download failure.
- **The URL works in the script but not in Jellyfin or Plex:** Ensure the
  media-server host/container can access the internet, check the provider/DVR
  status, and verify channel mapping.
- **No programs appear:** Make sure the XMLTV provider is configured as guide
  data (not as a tuner or M3U playlist), wait for the guide refresh to finish,
  and map the guide channels to the tuner channels.

## Keep the URL private

The URL contains the device's `DeviceAuth` value. Treat the full URL as a
private credential: do not post it in public issues, screenshots, logs, or
messages. Paste it only into the media server you intend to use.

## License

This project is licensed under the [GNU General Public License, version 3.0](LICENSE).

## References

- [Jellyfin Live TV setup guide](https://jellyfin.org/docs/general/server/live-tv/setup-guide/)
- [Jellyfin Live TV overview](https://jellyfin.org/docs/general/server/live-tv/)
- [Plex: Using XMLTV for guide data](https://support.plex.tv/articles/using-an-xmltv-guide/)
- [Plex: Live TV & DVR setup and management](https://support.plex.tv/articles/225877347-live-tv-dvr/)
