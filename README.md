# AutoSendCaptures

A small Windows automation: every **screenshot or screen recording** I make on my PC shows up in my **Android phone's Gallery** by itself, with nothing to click. If the phone can't be reached, a **backup copy goes to Google Drive**.

## Why I built it

I record my laptop screen a lot: mostly my work sessions with AI (Claude), so I can watch later exactly how something was built and redo it myself. But I watch and share things mostly **on my phone**, not on my laptop.

Getting those recordings onto my phone was slow and annoying:

- **Phone Link** shows my phone on my PC, but it's mainly made for phone → PC. Sending files **PC → phone** meant opening folders and dragging files by hand, one by one.
- I kept forgetting to do it, so recordings piled up on the laptop. At one point I had to ask Claude to find every screen recording since a certain date and move them all to my phone in one go.
- Big videos sometimes failed halfway, and I only noticed later.

So I wanted it to happen **by itself**: I make a capture on the PC, and a minute later it's in my phone's Gallery, with nothing to click and nothing to remember. I built this script with the help of Claude, and added a **Google Drive backup** for when the phone isn't connected, so no capture is ever lost.

*Version française : [LISEZ-MOI.txt](LISEZ-MOI.txt)*

<img src="docs/phone-link-settings.jpg" width="600" alt="Phone Link settings on the PC, connected to my Android phone">

*Phone Link on my PC, connected to my phone. The script uses this connection: Phone Link shows the phone's storage as a folder on the PC, and the script copies each new capture into it.*

## What it does

1. Starts by itself when I log in to Windows (Task Scheduler), hidden in the background.
2. Every 20 seconds, it checks the captures folder for new `.png` images and `.mp4` videos.
3. It waits until a file is **finished**: the size has stopped changing and nothing was written for 30 seconds, so a recording still in progress is never sent.
4. It copies the file to the phone through **Microsoft Phone Link**, which shows the phone's storage as a folder on the PC:
   - videos go to `DCIM\Screen recordings`
   - images go to `DCIM\Screenshots`
   Both folders appear in the phone's Gallery.
5. It checks that the copy has the same size as the original before marking it as sent (`sent.txt`). If not, it tries again on the next round.

### Plan B: Google Drive backup

If Phone Link still hasn't worked **10 minutes** after a capture (phone disconnected, Phone Link closed...), the script drops a copy in a separate Google Drive folder (`G:\My Drive\Captures-secours`). As soon as the file finally reaches the phone, the Drive backup copy is **deleted automatically**, so nothing is stored twice.

## What it doesn't do

- Nothing is deleted from the PC: originals stay where they are.
- No internet upload except the optional Google Drive backup; the phone copy goes through Phone Link.
- Files that existed before the first run are ignored, so it doesn't send gigabytes at once.
- No AI is involved while it runs: it's a plain PowerShell script.

## Setup

Requirements: Windows 10/11, PowerShell, Microsoft Phone Link connected to an Android phone with file access, and optionally Google Drive for desktop (drive `G:`).

1. Download `AutoSendCaptures.ps1` into a folder of your choice.
2. Open it and edit the two lines at the top:
   - `$src`: the folder where Windows saves your captures
   - `$phone`: your phone's storage folder as shown by Phone Link (under `C:\Users\YOUR_NAME\CrossDevice\`)
3. Test it in PowerShell:
   ```
   powershell -ExecutionPolicy Bypass -File .\AutoSendCaptures.ps1
   ```
4. To start it automatically at log-in, create a scheduled task that runs:
   ```
   powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\path\to\AutoSendCaptures.ps1"
   ```
   with the trigger "At log on".

The script writes `sent.txt` (files already sent), `drive.txt` (files backed up on Drive) and `log.txt` (one line per action or error) next to itself.

## What I learned

PowerShell scripting, watching a folder safely (waiting for files to finish), checking that a copy is complete, a fallback plan when the main route fails, and running a script automatically with Windows Task Scheduler.
