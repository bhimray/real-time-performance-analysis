# Recording-based output names
User explicitly supersedes immutable derived-output naming: remove UUID/random
identifiers and replace prior derived output for the same recording. Delete only
the specifically named historical offline result. Raw source recordings, solver
behavior and numerical baseline are unchanged. Plan: introduce checked named-folder
replacement, apply to four UUID sites, check naming/path boundaries and lint.
