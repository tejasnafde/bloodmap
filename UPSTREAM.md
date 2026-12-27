# Notes for the Blood project

What this program ran into while it was written, with Blood 0.0.23 (d1b78d0b). Nothing here has been sent to anyone: the owner of this repository decides what is.

**No compiler or library bug was hit.** The entries are rough edges and wishes. Everything was compiled on GitHub's Windows Server 2025 runner.

## 1. No way to change the value inside an `Option` in place

- **Kind:** language wish, or documentation.
- **Reproduce:** `if mut slot.watch is .Some(w) { w.take() }`, where `take` needs `mut`.
- **Happens:** `syntax_error`: "`mut` can't start this expression". The message lists where `mut` may stand but not what to do for an `Option`.
- **Workaround:** `std.mem.replace(mut slot.watch, .None)`, change the value, and put it back (`Runner.pass_rumble` in `apps/bloodmap/run.blood`).
- **Would help:** the pattern itself, or this workaround in `blood guide language`.

## 2. The Windows calls of the standard library cannot be found from the guide

- **Kind:** documentation.
- **Happens:** a program can hold only one declaration of a system function, and the standard library already declares `CreateFileW`, `ReadFile`, `GetOverlappedResult` and others in `std.rt.WinKernelSys`. A comment there says that differing declarations end in `conflicting shard record`; `blood guide ffi` does not mention it. It did not happen here, because the shapes were copied from that file.
- **Would help:** a paragraph in `blood guide ffi`, and overlapped requests as an example.
