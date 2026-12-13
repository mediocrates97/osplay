Osplay Viewer for the HP

1. On the HP, press Windows+R, run winver and check for Windows 10 version
   22H2, OS build 19045. Stop and report the version if the build is older.
2. Plug in the HP and join the same home network as the Mac. Use 5 GHz Wi-Fi
   if available. In Windows network settings, mark this trusted home network
   Private so the viewer's inbound firewall rule applies.
3. Download the ZIP and the matching .zip.sha256 file from Releases at
   https://github.com/mediocrates97/osplay/releases. In PowerShell, run
   Get-FileHash against the downloaded ZIP and compare the SHA-256
   with the first value in the .sha256 file.
4. Right-click the ZIP, choose Extract All, then double-click
   Install-Viewer.cmd in the extracted folder. If SmartScreen appears and
   the checksum matches, choose More info, then Run anyway. Approve the
   administrator prompt for the viewer's firewall rule.
5. On the Mac, click the Osplay menu bar icon and choose Extend this Mac.
6. On the HP, open Osplay Viewer from Start. Click the Osplay icon in the
   notification area (check the overflow arrow if needed). Choose
   Use as display and select the Mac under Nearby computers. Verify and
   accept the matching six-digit code on both screens.
7. Drag a window from the Mac onto the HP display. Use it for ten minutes
   and press Ctrl+Alt+Shift+I on the HP to show the stats overlay. Record
   the frame rate and any visible stutter. Check that the HP stays awake
   for fifteen minutes on mains power.
8. Double-click Collect-Diagnostics.cmd. Share the Desktop file
   osplay-hp-diagnostics.txt and say how quickly the Mac appeared, whether
   pairing worked, whether the HP extended the desktop, how sharp the text
   was, where sound played and whether the HP dimmed, locked or slept.

To remove the viewer, quit Osplay from the notification area and run
Uninstall-Viewer.cmd from the extracted folder. This keeps your pairings.
To remove your settings and pairings as well, run Uninstall-Viewer.cmd
-Purge from a command prompt in that folder.
