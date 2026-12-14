# Mac Manager

A local macOS app for managing what is installed on your Mac, what is using its
memory, where its disk space went, and which ports are open.

Native SwiftUI. No dependencies, no package manager, no network access, no
background agent. It reads the same system tools you would run by hand
(`lsof`, `ps`, `du`, `vm_stat`, `sysctl`, `mdls`) and puts them behind one window.

![Overview](docs/screenshots/overview.png)

## Build and run

```bash
./build.sh && open "build/Mac Manager.app"
```

To install it in your Applications folder as well:

```bash
./build.sh --install
```

Once a copy is installed, every later `./build.sh` updates it, so the copy that
Launchpad and Spotlight open is always the current one. The sidebar shows the tab
count and build date at the bottom, which is the quick way to tell which build is
running.

Requires the Xcode Command Line Tools (`xcode-select --install`). Nothing else.

## System tabs

**Overview** — memory, storage, app count and open ports at a glance, plus large
apps you have not opened in over six months.

### Health

Diagnoses hardware, software, startup, port and security problems, and attaches
the fix to each one: what was found, why it matters, numbered steps to do it by
hand, a Terminal command with a Copy button, and — where it is safe — a button
that does it.

- **Security** — known malware persistence, startup items launching from hidden
  or temporary locations, firewall, FileVault, Gatekeeper, System Integrity
  Protection, Full Disk Access.
- **Hardware** — battery capacity and condition, the drive's SMART
  self-diagnosis, free space, memory pressure and swap, thermal throttling, time
  since the last restart.
- **Software** — pending macOS updates, apps that crashed repeatedly this week,
  processes pinned at high CPU, whether any backup exists.
- **Startup** — launch items left behind by uninstalled apps, which macOS keeps
  trying to start, and how many items start with the Mac.
- **Ports** — anything reachable from the network.
- **Cleanup** — reclaimable caches, a full Trash, stale diagnostic reports.

The check only reads. It runs a few seconds after launch and badges the sidebar,
so a serious finding does not wait for the tab to be opened.

Every one-click fix is confirmed first and is reversible: files go to the Trash
or to a quarantine folder, processes are asked to quit rather than killed.
Disabled startup items are *moved*, renamed to their full original path so two
files cannot collide and each records where it came from. Security settings are
never switched by the app — the button opens the right pane. Where an
administrator is needed, macOS's own password prompt appears once for the whole
batch; the password never passes through the app.

Hardware findings carry a **root cause measured on this Mac**, not general
advice: a fast-draining battery names the processes using power and the apps
preventing sleep; memory pressure names the apps holding the memory and offers
to quit them; a full disk names the folders; kernel panics list the third-party
drivers installed, since those are the usual culprits. It also reports thermal
throttling, processor overload, shutdown stalls, drivers awaiting approval and
weak Wi-Fi signal.

**Drives that will not mount.** An external drive that is detected but not
mounted does not appear in Finder, which looks exactly like the Mac not finding
it. The check separates the layers — USB device, disk, volume — and when the
volume's format is handled by third-party software whose kernel extension is not
loaded, it says so. That is the usual result of a macOS upgrade: third-party
kernel extensions stay switched off until they are approved again.

**Charging** is diagnosed from the battery controller: whether a charger is
detected, its wattage, and whether the battery is charging, full, or held. A
charger that is connected while the battery is neither charging nor full gets a
root cause — a hold around 80% from Optimised Battery Charging or a charge limit,
an adapter that negotiated 0 W, or one too weak for the load. The app only ever
reads power state; it has no code that can change charging.

**Every change is recorded.** The Health tab lists everything the app has ever
changed on the Mac — quarantined files, disabled startup items, processes asked
to quit, anything moved to the Trash — with the exact items and how to undo each.
Quarantined startup files have a **Restore** button that puts them back where
they came from, with the ownership launchd requires, and reloads them. Known
malware is the one thing it refuses to restore.

Fan speeds, internal temperature sensors and SSD wear counters need root access,
which the app never takes. For those, the tab explains how to run Apple
Diagnostics.

The malware check matches launchd labels from published indicators. It is a
tripwire, not an antivirus.

### Startup

Everything that starts with the Mac: launch agents for your account, agents and
services installed for all users, and login items. Each row shows when it starts,
whether it is running and how much memory it holds, and which installed app it
belongs to.

Three actions, because they are three different commitments:

- **Disable** stops the item and tells macOS not to load it again. The file is
  untouched and **Enable** reverses it exactly, so it acts on one click.
- **Remove** also moves the file to quarantine, after a confirmation.
- **Uninstall** opens the app uninstaller for the app behind the item, which
  lists every file before anything moves and takes the startup items with it.

Leftover items whose program no longer exists are flagged, with one button to
remove them all. Ownership is decided by where the program lives, and by bundle
identifier only when exactly one app can match — an updater is never pinned on
the wrong app from a vendor that ships several.

Login items are managed by macOS, which gives third parties no way to edit them,
so those rows open the Login Items settings pane instead.

### Applications

Everything in `/Applications` and `~/Applications` with its version, size, and
the date you last opened it. Removing an app also finds the support files it
scattered through your Library folders, which a plain drag-to-Trash leaves
behind — often far larger than the app itself. Apps on the sealed system volume
are listed for context and marked *Protected*.

![Applications](docs/screenshots/applications.png)

### Memory

A live breakdown of app memory, wired, compressed and cached, with processes
grouped by the app that owns them — so a browser reads as one row instead of
forty. Quit asks nicely; Force Quit does not.

![Memory](docs/screenshots/memory.png)

### Storage

Disk capacity, plus the directories that quietly accumulate gigabytes. Each is
labelled *Safe to clear* or *Review first*. A **Reclaim all** button beside the
"safe to reclaim" figure empties every safe folder in one go, naming them all
before it starts. Folders are emptied, never removed, and anything macOS protects
is skipped rather than attempted.

![Storage](docs/screenshots/storage.png)

### Explore

Finder hides `~/Library` and every dot-folder, which is where large caches
accumulate. Explore lists everything, biggest first, with a Hidden badge on
anything Finder omits and breadcrumbs to drill down. Folders are listed instantly
and measured afterwards.

### Growth

**What changed, where, and when — drillable to the file, for any period.**

Most disk tools show what is *big*. This shows what *grew*, attributed down the
tree. Pick a folder and a window — 24 hours, 7 days, 30 days, 90 days, a year, or
any date you choose — and it lists which subfolder the growth landed in, then
lets you open that subfolder and see the same breakdown one level deeper, all the
way to the individual files.

It needs no prior snapshot and no background agent. Every file records when it
was created and when it was last written, so growth over any period is read
straight off the disk. A file created inside the window counts as **Added**; one
created earlier but rewritten inside it counts as **Updated** — which separates
real growth from an application merely touching its own files. On the machine
this was built on, a 30-day window over Application Support showed 24.24 GB
added against 740 MB updated, so almost all of it was genuinely new.

One pass collects the changed files; every level of drill-down is grouped from
that list, so navigating deeper is instant however large the tree.

The scan starts when you open the tab and reports what it is doing as it goes.
Scale is the limit rather than efficiency — a home folder means walking about
1.4 million inodes, roughly 70 seconds, and a kernel-side `find -newermt` over
the same tree was no quicker. Smaller folders are immediate: Desktop takes under
a second. A Stop button abandons a scan in flight.

The one thing timestamps cannot show is deletion — a removed file leaves nothing
behind to read a date from. Measured snapshots cover that, and are kept alongside
as *Folders that shrank*.

### Ports

Every TCP port in the LISTEN state, which process owns it, and whether it is
reachable from your network or only from this Mac.

![Ports](docs/screenshots/ports.png)

## File tabs

### Find

Search your files by meaning as well as by name, and tag them.

Scoring is hybrid on purpose. Meaning alone is not trustworthy on short
filenames — asked for "work slides" a pure embedding search ranked a holiday
photo above an actual presentation — so keyword matching against names, folders,
tags and file kind carries most of the weight, and semantic similarity fills the
gaps a keyword misses. Asking for "spreadsheet budget" surfaces a `.csv` with
neither word in its name.

The embedding model is Apple's, running on this Mac. Nothing is uploaded.

Vectors are quantized to Int8 — 512 bytes per file rather than 4 KB. Measured
against full precision the worst cosine error is 0.006, far too small to change
a ranking, and it takes a 43,000-file index from ~170 MB of memory to 22 MB.
Embedding runs across all cores at roughly 1,600 files/sec, so that index builds
in about 40 seconds. The default limit is 250,000 files and is adjustable in the
tab; search works lexically while embedding is still running.

Tags are real macOS Finder tags, written to the `_kMDItemUserTags` extended
attribute — so tags set here appear in Finder's sidebar, and tags set in Finder
appear here.

### Organize

Sorts loose files in a folder into a structure — by type, by type and year, or
by year and month.

Nothing moves until you have seen the complete plan and approved it. Existing
subfolders are left alone, because they usually reflect a structure you already
chose. Nothing is ever overwritten: a name that is already taken gets a numbered
suffix. Every run records where each file came from, so **Undo** puts them all
back and removes the folders it created.

### Backup

Mirrors chosen folders to an external drive using rsync.

- **Never deletes.** `--delete` is not used, so removing a file on your Mac never
  removes it from the backup.
- **Always previewable.** A dry run lists exactly what would be copied first.
- **Versioned.** Replaced files move into a timestamped folder rather than being
  overwritten, so previous versions stay recoverable.
- **Reports progress in detail.** Live file count, bytes copied against the
  total, current file, transfer rate and estimated time, plus a per-folder
  comparison of what is on this Mac against what is on the drive. Progress is
  measured in bytes rather than files, because one file can be a gigabyte and
  the next a kilobyte.
- **Skips build junk.** On the machine this was built on, excluding
  `node_modules` and friends took one folder from **679,767 files to 60,752**,
  and the scan from 44 seconds to 3.
- **Carries tags.** NTFS and exFAT drives cannot store extended attributes, so
  tags would be silently lost on copy. They are written alongside the backup as
  `tags.json` instead.

The tab leads with one control that carries its own status. Before anything has
run it reads **Backup**; while a run is in flight it reads **Backup in
progress…** over a moving gradient with the live percentage and the file
currently being copied; once runs have completed it reads **Backup (12 backups ·
last 9 Sep at 21:40)**. The count and date are stored on disk, so they are still
right after a relaunch, and a failed run does not inflate the count.

The motion is deliberate rather than decoration: a static bar at 4% looks exactly
like a frozen one, and a single large file can take minutes without the number
moving. Continuous movement is what distinguishes working from hung.

**Interruptions are expected, not exceptional.** A run is journalled to disk as
it proceeds, so a backup cut short — the drive unplugged, the Mac asleep or shut
down, the app quit — is picked up where it stopped rather than started over.
Folders that finished are skipped; within a folder rsync skips files that already
match; `--partial` keeps a half-written file so it continues rather than
restarting. Unplugging the drive stops the transfer immediately rather than
letting rsync write into a mount point that is no longer there, and reconnecting
it offers to carry on.

**State survives corruption.** Everything the app remembers is written
atomically with the previous good version kept alongside. A crash mid-write
leaves the old file intact rather than a truncated one; a file that will not
decode is restored from its backup automatically; and if both are unreadable the
bad file is set aside rather than deleted, and the app starts fresh instead of
failing at launch. The Backup tab lists every state file and whether it reads
cleanly.

It is a mirror with history, not a Time Machine replacement — it does not
snapshot your whole system, and a drive that lives next to your Mac is not
protection against fire or theft.

### Duplicates

Finds files that are byte-identical under different names, and files that share
a name but differ inside. Comparison is by content: group by exact size, compare
the first 64 KB, then hash the whole file for anything still matching. Same-name
files with different contents are listed separately as versions, with nothing
preselected.

## Optional accelerators

The app works with nothing installed. If certain tools are present it uses them,
because measurement showed they are meaningfully faster:

**rsync 3** (`brew install rsync`) — macOS ships openrsync, which reports itself
as "2.6.9 compatible" and does not implement the 2008 protocol with incremental
file lists, the feature that matters most when there are many files. Measured on
2,000 small files: **4,348 files/sec against 2,857**, and an unchanged re-scan in
**0.03s against 0.13s**. Detected automatically; the Backup tab says which engine
is in use.

Two others were measured and deliberately **not** adopted:

- **fclones** finds duplicates about 5x faster than the built-in scan (2.3s
  against 12s on the same folders). Worth having, but the built-in scan is
  correct and dependency-free, so it stays the default.
- **dua** measures folder sizes far faster than `du` — `~/Library` in 9 seconds
  against over five minutes. But it counts hardlinked content once per link
  where `du` counts it once in total, and with 27,546 hardlinked files under
  `~/Library` that is a 30 GB difference. For a tool whose whole job is
  reporting sizes accurately, the faster number is the wrong number.

## Exclusions

One list, shared by search indexing, backups and duplicate scans — a folder not
worth backing up is rarely worth indexing either, and separate lists drift apart.

Recommended defaults cover build output (`node_modules`, `DerivedData`, `Pods`,
virtual environments), system junk (`.DS_Store`, `Thumbs.db`, `.Spotlight-V100`)
and caches. Judgement calls ship switched **off** rather than assumed: `.git` is
your version history, `build` and `dist` sometimes hold real files, and disk
images are large but often irreplaceable.

Patterns follow rsync's own syntax, so the same list is handed straight to it. A
bare name matches any file or folder called that, `*.ext` matches an extension,
and anything containing a slash matches part of a path.

## How removal works

**Nothing is ever deleted. Everything goes to the Trash.**

That is a deliberate trade, and it has one consequence worth stating plainly:
*moving 4 GB of caches to the Trash does not free 4 GB until you empty the Trash.*
The app says so at every point where it matters, and gives you a button to open
the Trash in Finder. It will not empty the Trash for you — that is a permanent
deletion, and it stays your decision.

Before anything moves, you see the exact list of files with their sizes and can
uncheck any of them.

### How leftover files are matched

Conservatively, on purpose:

- **Bundle identifier prefix** in the folders keyed by identifier
  (`~/Library/Containers`, `Caches`, `Preferences`, `HTTPStorages`,
  `Group Containers`, `LaunchAgents`, and the machine-wide equivalents).
- **Exact folder-name match** in the few places keyed by app name
  (`~/Library/Application Support`, `Caches`, `Logs`).

Anything ambiguous is left out rather than guessed at. A missed leftover file
costs a few megabytes; a wrong match costs you data.

## Permissions

macOS protects some folders behind **Full Disk Access**, and no application can
grant itself that — an app able to switch on the thing that protects you from
apps would be no protection at all. So Mac Manager detects what is blocked, says
what it costs you, opens the exact settings pane and reveals itself in Finder so
it can be dragged into the list.

Without it, 9 of the entries in `~/Library/Caches` on a typical Mac are
unreadable, along with your Photos library, Mail and Safari data — invisible to
scans and missing from backups.

Protected items are now detected *before* anything is attempted, rather than
being tried and failing. Anything the app genuinely cannot move itself is handed
to Finder in a single call, so at most one authentication prompt appears where
there used to be one per file.

**Granting it quits the app once.** When Full Disk Access is switched on, macOS
quits Mac Manager and reopens it so the access takes effect. That is macOS's
doing, not a crash.

**The grant survives updates only with a stable signature.** macOS ties a privacy
grant to the app's code-signing identity. An ad-hoc signature has no identity
beyond the hash of the binary, so every rebuild looks like a different app and
the grant silently stops applying. `build.sh` therefore signs with a local
certificate named `Mac Manager Local` when one is in the keychain; the identity
is then pinned to the certificate and stays the same across rebuilds. Without the
certificate the build falls back to ad-hoc signing and access has to be
re-approved after each build.

- **Administrator password** — only when removing something owned by root. Finder
  asks, once, for the whole batch. The app never runs `sudo`.
- **Automation (Finder)** — same case, prompted once by macOS.

## Known limits

- `lsof` only reports processes your account can see, so ports owned by root or
  another user are not listed. The Ports tab says this on screen.
- System apps in `/System/Applications` are shown for context but marked
  Protected — they are on the sealed system volume and cannot be removed.
- Sizes come from `du`, which measures actual blocks used. Apps sharing files
  through hard links can read smaller than expected.
- The app is signed ad-hoc, not notarised. It is built from source on your own
  machine, so Gatekeeper does not quarantine it.

## Layout

```
Sources/
  MacManagerApp.swift      app shell, sidebar, shared state
  Support/                 shell wrapper, formatters, design system
  Models/                  data types
  Services/                AppScanner, MemoryMonitor, StorageScanner, PortScanner
  Views/                   one file per tab, plus the uninstall sheet
                           (ExploreView is the hidden-file browser)
Tools/MakeIcon.swift       app icon, drawn in code
build.sh                   compile, bundle, sign
```

## License

MIT — see [LICENSE](LICENSE).
