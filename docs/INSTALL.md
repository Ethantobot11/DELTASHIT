# Installing DELTASHIT on Wii U

## Requirements

- A Wii U with **Aroma** (WUHB files only run in Aroma)
- An SD card

## Install

1. Copy `DELTASHIT.wuhb` to your SD card, for example:
   ```
   sd:/wiiu/apps/deltashit/DELTASHIT.wuhb
   ```
2. Launch the **Homebrew Menu** on the Wii U and start DELTASHIT.

The `.wuhb` already contains the game assets, so nothing else is needed.

## Troubleshooting

### Error 155-0206 after updating the WUHB

This is a known Wii U menu cache issue that can happen after replacing a
WUHB with a new build - the console keeps the old entry. Try, in order:

1. Start any other app, close it, then start DELTASHIT again.
2. Reboot the console.
3. Rename the file (e.g. `DELTASHIT-2.3.wuhb`) or delete the old one before
   copying the new one - the menu treats the file name as part of the app
   identity and rebuilds its icon/cache.

### The icon is generic / missing

Same cache as above: reboot or rename the WUHB. The icon, TV and GamePad boot
images are embedded in the WUHB.

### The game hangs at the boot image

G2X writes a boot log to the SD card:

```
sd:/G2X_boot.log
```

The last line tells where it stopped (SDL init, renderer, ProcUI, input,
state creation...). Please send that file when reporting a hang.

### Assets

Assets are read from the WUHB content. As a fallback G2X also looks in
`sd:/assets/` and `sd:/DELTASHIT/` if the content is not mounted.
