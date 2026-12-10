# Reference snapshot — kernel 7.3.4 (known-good)

Frozen copy of the working unlock kit as verified on
**kernel 7.3.4-310.t2.fc45.x86_64** (2026-12-10): cap range 20–50 W restored,
daemon holds fixed 40 W, patched amdgpu loads clean (no oops), 40 W baseline
decode unchanged vs 50 W with zero thermal governor pauses.

Files are byte-identical to the repo-root scripts at snapshot time; they are
kept here unchanged as the known-good reference. Newer kernel series get new
scripts at the repo root (or a sibling `reference/kernel-<series>/` folder
once verified) — this snapshot is never edited in place.

Patched module artifact from this snapshot: `amdgpu.ko.xz` md5
`5e173311b1286e9fe416fc725075c68d` (build recipe: `build-amdgpu-patched.sh`).
