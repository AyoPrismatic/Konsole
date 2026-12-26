# Changelog

## ayoprismatic/konsole 1.0.2

- Enabled strict mode and optimization level 2 across the package and test scripts.
- Reduced work during fuzzy matching by reusing one row of edit distances and skipping candidates beyond the scoring cutoff. Only the distance calculation uses `@native`.
- Reused lowercase sort keys when building command suggestions and skipped sorting results already in rank order.
- Added regression tests for exact distances, scoring cutoffs, ranking ties, shared aliases and quoted suggestions.

## ayoprismatic/konsole 1.0.1

- Faster suggestion filtering and sorting. Fuzzy matching skips edits that cannot improve a score, and sorting reuses lowercase names.

## ayoprismatic/konsole 1.0.0

Fork of `kyrorblx/konsole@0.1.11` (c7db773). Same public API, `Kommand.watch` returns a function that stops it. Every fix
has a test in `test/spec.luau` (`lune run test/spec`). Layout, input and remotes were not tested in Studio.

### Changed

- The built-in command `ranks` is not registered. The owner of this fork removed it, its module is still in `cmds/10`.

### Fixed: server

- A player query took the first player whose user name or display name matched. An exact user name wins now, several
  equal display names are "more than one player".
- A request has to be a text of up to 8192 characters, also for `Dispatch.execute` with a player.
- A rank resolver that throws gave the assigned rank, and the highest one in Studio and to the owner of the game. It means
  rank 0 and a warning.
- Hosting twice answered twice. Players get the list of commands once per second at most, and one update for all commands
  that are defined together.
- A rank that is defined again kept its old names. Cooldowns that are over were kept for good.

### Fixed: client

- Suggestions and arguments with quotes were cut. Inside of quotes, a doubled quote is one: `say "a ""b"" c"`.
- A client that started more than 8 seconds before the server hosts never got its commands.
- Two windows destroyed each other and left chat and mouse as they were. One is open at a time, and other things in
  PlayerGui that are named Konsole stay.
- Changing the mouse driver restored the mouse through the new one.
- Results of commands that overlap are shown below their command.
- Scrolling after the content moved jumped back. Tables show `false`. An old chat binding disconnected the new one.
- Clients that were destroyed and made again kept the old ones in memory.

### Faster (medians of offline Lune runs against 0.1.11)

- Typing with 100 matching commands -76%, moving over the suggestions -70 to -75%, 100 commands with results -49%, defining
  200 commands with an open window -91%.
- Running a command costs about 1 microsecond more (+9 to +15%), for the doubled quotes and the checks of requests.

### Not changed

- Text after the last argument is ignored. An optional argument in front takes the first value if it fits.
- `server` commands have no limit of requests per second besides their cooldown.
