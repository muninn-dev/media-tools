# media-tools

Two small Bash scripts for keeping a photo and video archive tidy:

- **media-import** copies photos and videos from camera and drone SD cards
  into your archive, renamed and sorted by brand, year and event. It also
  checks every copy against the original.
- **media-organize** moves old photos and videos that are already in your
  archive into the same structure.

A third script, **media-setup**, asks how you want things organised. It runs
by itself the first time you start either of the two scripts.

The result looks like this, depending on your settings:

```
Media/
├── Photo/
│   ├── Canon/2025/08 Holiday/20250820-143000-1234-Holiday.CR3
│   └── DJI/2025/08 Holiday/20250821-101500-0007-Holiday.DNG
├── Video/
│   └── DJI/2025/08 Holiday/20250821-102000-0042-Holiday.MP4   (+ .SRT)
└── Export/                      (edited Lightroom/Photoshop exports)
```

File names are `YYYYMMDD-HHMMSS-NNNN-Event.EXT`: the date and time the photo
was taken, the camera's own image number, and the event name.

## Requirements

- Linux with Bash 4 or newer, and the usual GNU tools (`find`, `awk`, `cmp`)
- [exiftool](https://exiftool.org/), required:
  `sudo apt install libimage-exiftool-perl` (Debian/Ubuntu)
- `notify-send`, optional, for a desktop notification when verification is done:
  `sudo apt install libnotify-bin`
- `udisksctl`, optional, to eject the SD card (part of udisks2)

## Installation

```bash
git clone https://github.com/muninn-dev/media-tools.git
cd media-tools
./install.sh            # copies the three scripts to ~/.local/bin
```

`install.sh` asks before it replaces a file that already exists. You can also
copy the three files yourself. Keep `media-setup` in the same folder as the
other two, or somewhere in your `PATH`.

## Settings

The first time you run `media-import` or `media-organize`, they ask:

1. Where `media-import` should copy to (default `~/Media`)
2. Where the archive that `media-organize` tidies up is (for example on an
   external disk)
3. The folder structure: separate photo and video folders, the folder for
   exports, and whether there is a folder per camera brand. You can also
   list your own camera models, so photos from other cameras go to one
   shared folder.
4. Event folders by month (`2025/08 Holiday`) or by year (`2025/Holiday`)
5. Which file types to handle: RAW, JPG/HEIC, PNG, video
6. Whether `media-import` should ask "Private or work?" for each event
7. Favourites from the camera: which photos count (stars, protected or
   both), the subfolder for them, and what to do when there are favourites
   on the card (see [Favourites](#favourites-rated-or-protected-in-the-camera))
8. How long an event goes on when you import several times (default 4
   hours, see [Several imports](#several-imports-from-one-event))
9. Backup folder on an external disk, your name for the copyright notice,
   and whether to make JPGs of the favourites, ready to send (see
   [In the background](#in-the-background-after-an-import))

The answers are saved in `~/.config/media-tools/config`. To change them:

```bash
media-setup              # or: media-import --setup / media-organize --setup
media-setup --show       # show the current settings
```

The file is plain `KEY="value"` lines, so you can also edit it by hand.
A few advanced settings are only in the file:

| Setting | Meaning |
|---|---|
| `NOTIFY="off"` | no desktop notification |
| `UTC_BRANDS="DJI"` | brands whose clock runs on UTC; their times are converted to local time |
| `EXPORT_INBOX`, `EXPORT_ROOT` | where `media-import --sort-exports` reads from and sorts into |
| `CARD_ROOT` | where SD cards are mounted (default `/media/$USER`) |

## media-import

```bash
media-import                   # find the SD card and start
media-import --card FOLDER     # a card mounted elsewhere, or any folder
media-import --all             # this run: everything together
media-import --favourites-first / --favourites-only
media-import --new             # start a new event now
media-import --yes             # continue the last event without asking
media-import --verify          # compare every copy with the card before ejecting
media-import --backup          # copy the archive to the external disk now
media-import --sort-exports    # sort edited photos next to their originals
media-import --stats           # statistics per camera and lens
media-import --help
```

1. Insert the SD card and open it in your file manager, so it is mounted.
2. Run `media-import`. It lists the dates on the card.
3. Pick the dates that belong to one event (for example `1-3` or `1 2 4`) and
   type a name for it. Repeat for more events.
4. Confirm. It checks that there is enough space (one line), then copies
   everything. The originals stay on the card.
5. It tells you whether everything on the card is imported. The card can be
   ejected right away; the copies are checked in the background.

### Fast copying, checked afterwards

The SD card is the slow part, so it is read only once: a checksum is made
while each file is copied. Then the card can go back into the camera, while
the copies are read back from the disk and checked against the checksums in
the background. You get a desktop notification when that is done. **Wait
for it before you format the card.** A bad copy is renamed to `.bad` and
copied again at the next import.

`media-import --verify` compares every copy with the card before the card is
ejected instead – slower, for when you want to be certain on the spot.

### In the background after an import

1. **JPGs to send**: each favourite as a JPG in `~/Pictures/Send/Event/`. For
   RAW files this is the full-size JPG preview the camera stores in the file,
   so it takes a few seconds and looks like the photo on the camera screen
   (no editing). `SEND_JPG`, `SEND_ROOT`
2. **The check** of the copies (see above).
3. **Copyright**: `© {year} {creator}`, where `{year}` is the year the photo
   was taken – so it is always right, also in January. For RAW files it is
   written to an `.xmp` file next to the photo (the RAW file itself is not
   changed), together with the camera's stars, since editors that read the
   `.xmp` file use it instead of the stars in the RAW file. JPG files get it
   inside the file. `CREATOR`, `COPYRIGHT` (only when `CREATOR` is set)
4. **Backup**: when the external disk is connected, the whole import folder
   is copied there with `rsync`: new and changed files only (also `.xmp`
   files from your photo editor). Nothing is ever deleted on the backup disk.
   Photos that `media-import` moves (to `Picks/`) are moved there too. Run
   `media-import --backup` at any time, for example after editing.
   `BACKUP_ROOT`

The backup folder must be confirmed once (`media-setup` or
`media-import --backup`). This marks it with a small file
`.media-tools-backup`, so a backup never goes to an empty folder on the
computer itself when the disk is not connected.

Notes:

- If a photo exists as both RAW and JPG, only the RAW file is imported.
- Tools used: `exiftool`, plus `rsync`, `b2sum`, `flock` and `setsid`, which
  most Linux systems have.
- DJI subtitle files (`.SRT`) are copied along with their video.
- Files that are already imported are skipped, even if you have moved them
  since. The import history is kept in `~/.local/state/media-tools/`.
- `--card` works with any folder, not only SD cards, for example photos
  copied from a phone. The files are copied and verified; the folder is
  left as it was.

### Favourites (rated or protected in the camera)

Give the best photos stars in the camera, or protect (lock) them – for
example during a break at an event. `media-import` sees them as favourites:

```
   3)  2025-08-21   412  photos       3 videos  ★  23
...
✔ «Event» added (412 photos, 3 videos; ★ 23 favourite(s) first).
```

- Favourites go to a subfolder inside the event, by default
  `Photo/Canon/2025/08 Event/Picks/`. The rest goes to the event folder.
  Each photo is stored once; the stars also stay in the file, so Lightroom,
  darktable and digiKam show them.
- What happens is chosen in `media-setup`, so a normal run needs no extra
  questions:
  - **favourites first** (default): the favourites are copied and verified
    first, and you get a notification, so you can start editing or sending
    them. Then the rest is copied.
  - **only the favourites**: the rest stays on the card, and the card is
    reported as *not* fully imported. Import the rest later with
    `media-import --all`; it goes to the same event folder automatically.
  - **everything together**, or **ask every time**.
- `--all`, `--favourites-first` and `--favourites-only` override the setting
  for one run.
- If a photo exists as RAW and JPG, a star on either of them counts.
- If the card is locked (the lock switch on the SD card), every file looks
  protected, so protection is not used then; stars still are.
- `--stats` shows how many of your files were favourites.

### Several imports from one event

At a sports event, a wedding or a festival you may import 1–10 times. If
you import again within 4 hours of the last import (`SESSION_HOURS`), the
event simply continues:

```
── Continuing «Event» ──────────────────────────
  Last import 13 min ago. For a new event: media-import --new
  New on the card:  312 photos, 2 videos, ★ 14
  Starred since the last import: ★ 3  (moved to Picks with the star)

Copy to «Event»? [Y/n]
```

- One Enter: only the files that are new on the card are copied, to the
  same folder, favourites first. `--yes` skips the question.
- Photos you starred or protected in the camera *after* they were imported
  are copied again with the star, verified, and moved to `Picks/`. Side
  files next to the old copy (`.xmp`, `.srt`) move along. If you already
  added the old copy to a photo editor, the editor will see it as moved.
- When everything is verified, the SD card is ejected, so it can go straight
  back into the camera.
- Files on the card from before the event are left for later
  (`media-import --new`). The time window moves with every import, and also
  works past midnight.
- Answer `n` to get the normal date list instead.

## media-organize

> **media-organize does not change anything unless you add `--do`.**
> Without `--do` it only shows what *would* happen, and writes the full list
> to `~/media-organize-plan.txt`. Even with `--do` it asks before moving
> anything.
>
> **Test it on a copy first.** Copy a few folders from your archive to a test
> folder, point the archive setting at it (`media-setup`), and run
> `media-organize` with and without `--do` until you are happy with the
> result.

`FOLDER` can be any folder: inside the archive, or somewhere else such as
`~/Downloads/phone`. A relative path is relative to the folder you are in.
The files are moved from `FOLDER` into the archive.

```bash
# one old folder into one event (month level)
media-organize "Old/2013/Hiking 07.08" "08 Hiking"         # show the plan
media-organize "Old/2013/Hiking 07.08" "08 Hiking" --do    # move

# a big mixed folder, split into one folder per month: "05 Unsorted", ...
media-organize ~/Downloads/phone "Phone" --by-month

# a whole year folder: each subfolder becomes one event, named after the
# old folder name without dates ("24.06 Wedding" -> "06 Wedding")
media-organize --year "Old/2020"

media-organize ... --video       # videos instead of photos
media-organize ... --png         # only PNG files (screenshots)
media-organize ... --file-date   # use the file time when there is no other date
media-organize ... --to "Work/Clients"   # put the files in another folder
media-organize --help
```

With event folders by year, leave out the month: `"Hiking"` instead of
`"08 Hiking"`.

How it works:

- Files are **moved**, never overwritten. On the same disk a move is just a
  rename. From another disk (for example `~/Downloads` to an external disk)
  a move is a copy followed by deleting the original, and that copy is
  **not** compared with the original. For files from outside the archive,
  `media-import --card FOLDER` is the safer choice: it copies, verifies every
  copy and keeps the originals.
- The date comes from the file (EXIF/QuickTime), or else from the file name
  (`IMG_20140712_183455.jpg` and similar). Files without a date stay where
  they are.
- `.xmp` sidecar files follow their RAW file. A JPG that has a RAW twin stays.
- If a file with the new name already exists, the two are compared. With
  `--do` it then asks (default No) whether to delete identical copies and
  JPG twins.
- Every move and delete is logged in `~/.local/state/media-tools/media-organize.log`.

## Photos from a phone or a download folder

Both scripts can handle a folder of photos copied from a phone, for example
`~/Downloads/phone`:

- **`media-import --card ~/Downloads/phone`** (recommended): copies and
  verifies, keeps the originals, and lets you pick the dates that belong to
  each event. Photos and videos are handled in one go.
- **`media-organize ~/Downloads/phone "Phone" --by-month`**: moves the files
  into one folder per month. Run it once without `--do` first. Videos need a
  separate run with `--video`, screenshots with `--png`.

Note that `media-import` copies to `IMPORT_ROOT` and `media-organize` moves to
`ARCHIVE_ROOT`. If those are different in your settings, the files end up in
different places depending on which script you use.

iPhone notes:

- HEIC photos are handled when JPG/HEIC is chosen in `media-setup`.
- The brand folder is `Apple/`. If you have listed your own camera models
  (`OWN_MODELS`) and the iPhone is not among them, the photos go to the
  folder for other cameras (`Misc/`) instead.
- `.AAE` files (iPhone edit information) are not photos; they are left where
  they are.
- Do not use `--file-date` on downloaded files: the file time is usually
  when the file was downloaded, not when the photo was taken.

## License

MIT, see [LICENSE](LICENSE). Copyright (c) 2026 Sturla Martin Kolding.
