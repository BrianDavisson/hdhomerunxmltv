# HDHomeRun XMLTV URL Generator

This repository contains small scripts that discover an HDHomeRun tuner on your
local network, read its `DeviceAuth` value, and print the corresponding
HDHomeRun XMLTV guide URL. The URL points to SiliconDust's XMLTV service:

```text
https://api.hdhomerun.com/api/xmltv?DeviceAuth=<DeviceAuth>
```

Use the generated URL as **program guide data** in Jellyfin or Plex. It supplies
TV listings; it does not provide the live TV stream, add a tuner to either
server, or run a web server. Configure the HDHomeRun as a tuner separately.

## Requirements

- An HDHomeRun device configured and reachable on your local network.
- Run the discovery script on a computer that can access the device's
  `discover.json` endpoint.
- An internet connection from the media server to
  `https://api.hdhomerun.com`.

The scripts use `http://hdhomerun.local/discover.json` by default. If that
hostname does not resolve on your network, use the Bash scripts'
`HDHOMERUN_DISCOVER_URL` override with the device's discovery URL, for example
`http://192.168.1.50/discover.json`.

## Generate the XMLTV URL

Run one of the scripts from this repository's directory:

### Linux or macOS

The standard Bash script requires `curl` and Python 3:

```bash
bash hdhomerunXMLTV.sh
```

If Python 3 is unavailable, use the alternative script, which requires `curl`
and the standard `grep`, `head`, and `cut` utilities:

```bash
bash hdhomerunXMLTV-nopy.sh
```

To use a different discovery address with either Bash script:

```bash
HDHOMERUN_DISCOVER_URL="http://192.168.1.50/discover.json" bash hdhomerunXMLTV.sh
```

### Windows PowerShell

The PowerShell script requires Windows PowerShell 5.0 or later:

```powershell
.\hdhomerunXMLTV.ps1
```

If `hdhomerun.local` does not resolve, set the discovery URL before running
the script:

```powershell
$env:HDHOMERUN_DISCOVER_URL = "http://192.168.1.50/discover.json"
.\hdhomerunXMLTV.ps1
```

If PowerShell prevents running the script due to the current execution policy,
you can run it for this invocation without changing the persistent policy:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\hdhomerunXMLTV.ps1
```

Each script prints the generated URL and tests whether the endpoint responds to
an HTTP `HEAD` request. Copy the complete URL from the output.

## Add the feed to Jellyfin

The XMLTV URL adds guide listings only. Jellyfin still needs to discover or be
configured with the HDHomeRun tuner.

1. Sign in to the Jellyfin Web client as an administrator.
2. Open **Dashboard → Live TV**.
3. Under **Tuner Devices**, click **+** and add or detect your HDHomeRun. Save
   the tuner if you have not already configured it.
4. In the **TV Guide Data Providers** section, click **+**.
5. Select **XMLTV** as the provider.
6. Enter a recognizable name and paste the complete generated XMLTV URL into
   the provider's URL field. Save the provider.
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
6. Select the language, paste the complete generated URL into the XMLTV
   filepath/URL field, and enter a guide name.
7. Continue to channel mapping. Match the XMLTV listings to the HDHomeRun
   channels, and disable any channels you do not want in the guide.
8. Finish setup and allow Plex to download the guide. Check **Live TV** in Plex
   to confirm that the listings appear.

Plex DVR recording requires an active Plex Pass. Check Plex's current
requirements for watching Live TV and using DVR in your account and region.

## Troubleshooting

- **The script cannot retrieve `discover.json`:** Confirm the computer running
  the script is on the same network as the HDHomeRun and that its discovery
  URL is reachable. Try the device's IP address with the Bash override if
  `hdhomerun.local` does not resolve.
- **The script cannot find `DeviceAuth`:** Confirm the discovery response is
  valid and belongs to your HDHomeRun device.
- **The script's URL test fails:** Confirm the computer has internet access and
  can reach `https://api.hdhomerun.com`. A successful `HEAD` test is only a
  connectivity check, not a guarantee that every guide channel will map
  correctly.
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
