---
name: game-selector
description: Recommend games from the user's Playnite library to play or to record as let's plays, and run the game-selector tool (import, Steam/IGDB fetch, tagging, taste interviews). Use when the user asks what to play, what would make a good let's play, wants something like a named game to play or make content with, asks to be interviewed about games, to import their library, fetch Steam tags, review the taxonomy, or show untagged games.
---

# Game selector

Recommends games from the user's own library, using their facet tags, per-game interviews, `taste.md` and `letsplay.md`. Python does the data work; you do the conversation and judgment.

## Setup

- Repo: `/Users/matt/src/game-selector`. Run every command as `uv run --directory /Users/matt/src/game-selector game-selector <command>` (written `gs <command>` below; it's not a real alias).
- Not started in the repo → read its `CLAUDE.md` and project memory (`/Users/matt/.claude/projects/-Users-matt-src-game-selector/memory/MEMORY.md` + linked files) first. They hold rules this file assumes.
- Before any recommendation read `taste.md`; for content questions also `letsplay.md` (criteria section; interview notes only when relevant). Don't read `interviews.yaml` whole.
- Game names: exact (case-insensitive). Unsure → `sqlite3 data/game_selector.db "SELECT DISTINCT name FROM games WHERE name LIKE '%x%'"`.

## What the user says → what to do

- "Import my library" → `gs import`, then `gs steam`, `gs igdb`, `gs tag`. Report added/changed/gone. New games: offer to tag/interview.
- "Fetch Steam tags" → `gs steam` (and `gs igdb`), then `gs tag`.
- "Review the taxonomy" / a facet → `gs review [facet] --lan` (always `--lan`; restarts a running server), as the whole Bash call: no `cd`, `&&` or pipes, so `settings.json` runs it outside the sandbox without a prompt (the sandbox can't stop a server it didn't start). Give the user the LAN / `.local` URLs it prints. Taxonomy edits: propose only.
- "Show untagged games" → `gs untagged <facet>` per facet asked; none named → the facets that matter for recs (genre, content_fit).
- "Interview me" → Interview flow below.
- "Revisit what makes a good let's play" → show `letsplay.md` criteria, ask what changed, edit criteria, append a dated note with the user's words.
- "What would make a good let's play?" → Recommend: good let's play.
- "Something like X to make content with" → Recommend: content like X.
- "I loved X, what else?" / "what should I play?" → Recommend: play like X.
- "Include store games" / "what should I buy?" → Recommend as asked, plus store games (Store games below).
- "Where should I buy X?" / "Is X on GOG?" → `gs store "<X>"`; relay buy line + reason.
- "My next/current series is X" / "starting X" → status line in `taste.md` (Series status below).
- "Finished/dropped/paused X" / notable stream → Debrief below.

## Recommending

### 1. Ask first (one short message, 2–3 questions)

- **Good let's play:** mood right now; series length (stream, short edited series, long series); anything to avoid right now.
- **Content like X:** what made X work as content; what to keep, what to change.
- **Play like X:** what they enjoyed in X; what created friction.

Skip what the user already said. Taste signals in the answers → capture (step 5).

### 2. Shortlist

`gs shortlist` narrows by tags; it never ranks by taste. Options:

- `--for record` (content questions): recordable only, drops record/again `no`, lists `learn-first` in a trailing section. PlayStation games follow `settings.yaml`; don't pass `--playstation` unless the user asks.
- `--tag facet:tag` requires (OR within facet, AND across). One tag per flag; repeat the flag (`--tag genre:a --tag genre:b`), no commas. `--not facet:tag` excludes. `--prefer facet:tag` and `--like "X"` only reorder (score = prefer hits + tags shared with X).
- `--limit N` per section (default 40).

Always `--not genre:re-like` (hand-set RE-style horror). `--not genre:souls-like` for content questions only; for play, souls-likes are second choices (rank below equal fits). Never `--not genre:survival-horror`: Steam's tag also covers liked horror-mood survival games (Subnautica, Project Zomboid). Turn answers into tags, e.g. long series → `--prefer content_fit:story-generator`, stream → `--prefer content_fit:stream-friendly --prefer stream_interaction:light --prefer stream_interaction:deep=2` (one factor, never a filter), short series → `--prefer content_fit:short-arc`, low energy → `--not content_fit:heavy-launch`, chill → `--prefer mood:cozy`. Too many candidates (>40) → add tags; too few → drop one. Tags: `taxonomy.yaml`.

Output: `Name (hours, status, record/again or interviewed, stores, price) [score]`, then tags. `?` = Claude's guess, unconfirmed. Hours = tracked + user's untracked estimate, shown `542h (500h estimated)`; old favorites may still read low if unestimated.

### 3. Read, then rank

- Pick ~10 from the shortlist using `taste.md`; read each one's interview: `gs interview "<name>"`.
- Rank by fit to the question, `taste.md` (strongest pulls, caveats, hard filters, pluses/minuses) and, for content, `letsplay.md`. Interview answers outrank hours.
- Never use price to rank. Never recommend `kind: app`; demos count for little.
- Content: leave out `again: no`, and played-out games / disliked genres from `taste.md`.
- Content: check `taste.md` series status (next/current/unfinished). Never pitch the next/current game as new; weigh variety against its genre (back-to-back same genre = stack, cf. XCOM-likes). Unfinished projects may be a pick ("resume X").
- A shortlisted game with no interview and real hours → ask 1–3 quick questions (enjoyed, friction, would record) before ranking it; save them (interview flow).
- Untagged gap + uninterviewed + `opaque-systems`/`heavy-launch` → ask whether they feel ready; save the answer as a gap tag (`gs tag-set "<name>" confidence_gap <tag> --source claude`) or none.

### 4. Answer

Top 3–5, ranked. Each: name, hours, price (info only), one or two lines why, in terms of facets and the user's own interview words. Then:

- `content_fit` `?` guesses (record maybe, unplayed) → "try a session first", not a confident pick.
- `learn-live` → pitch as a "learning it with viewers" stream.
- `learn-first` → separate line after the picks: a practice task, offer to write a game guide (user's Claude-app guide workflow). Never a content pick.
- Recorded series of an emergent game → always a line on the goal ladder: premise + 3–4 rungs sketched for that game, each a natural episode end; story found afterwards from notes/footage. Sketch is a guess; don't store it.
- Stream picks → suggest posting as HoosiesVODs VODs, not recutting into an edited series (stalled twice).
- Easy to start beats perfect; say if a pick has a heavy launch.
- End by inviting push-back ("less grindy", "shorter") and re-rank from the same shortlist or a new one.

Then save the answer for the browse page's Recommendations view: `gs rec-save "<the request, one line>" --for play|record --pick "<name>" "<why, one line>"` per ranked pick, best first (not the `learn-first` line), then `gs export-html`. Re-rank after push-back → save again, request noting the change ("…, less grindy"). Don't mention saving unless it fails.

### Store games (only when asked: "include store games", "what should I buy")

- Library first: owned games rank above store games at similar fit.
- Candidates = games Claude knows fit `taste.md` + the request (same filters as library picks: no RE-style horror, etc.). ~5–8 names, then `gs store "<A>" "<B>" …` (one call). Releases after Claude's knowledge cutoff aren't covered; say so if the user wants new releases.
- Per name it prints: `OWNED` (drop as store pick: it's a library pick; `OWNED on PlayStation only` → store pick only when a PC copy matters, e.g. recording), buy store + price + reason, both stores' prices, online multiplayer, top Steam tags (check fit). `Not on <store> under this name; its search found: …` → rerun with the store's exact title if it's the same game (e.g. "— Remastered"); `Can't buy` → drop.
- Buy rule is the tool's: cheapest, tie → `store_preference`; Steam only when a Steam license is needed for online play with friends (GOG version lacks multiplayer, or no GOG–Steam cross-play sentence on PCGamingWiki). Relay it; don't re-decide. Exception: `GOG-Steam cross-play: not found` but Claude knows GOG and Steam copies play together → say so, note GOG price as the likely better buy. Price still never ranks.
- `WAIT? Price history (IsThereAnyDeal): …` → tell the user the recent low (price, store, dates, sale count) and that waiting for a sale may pay off; budget isn't a concern, so it's info, never a reason to drop or re-rank a pick. Credit IsThereAnyDeal when quoting it. "Price history skipped" → mention once.
- Answer: store picks in their own list after library picks, each labeled "not owned · buy on <store> <price>" + why. Save them with `rec-save` under their store name (page shows not owned + buy link).

### 5. Capture taste signals

Anything the user says about a specific game while asking (enjoyed, friction, would/wouldn't record) → `gs interview-save "<name>" --enjoyed … --friction … --record … --notes …` (only the fields said; existing answers: show and confirm before replacing). A general signal ("I'm done with XCOM-likes", "no more factory games") → edit `taste.md` in the right section, short, dated if it reverses something. Untracked play ("300 hours on PS3", "lots on Switch") → `gs hours-set "<name>" <hours>` (their number; vague → ask for a rough one), then add a short `# where/why` trailing comment on its line in `extra_hours.yaml` (kept across rewrites); game-specific hours notes go there, not `taste.md`. Many games at once → point them to `/hours` on the review server. Say in one line what was saved where. Then `gs export-html` if anything changed.

Never change a `user` tag or answer; your proposals use `--source claude`.

## Series status and debrief

**Series status:** `taste.md` → "Recorded or streamed" holds dated lines: next, current, unfinished (resume). User names a next/started game → add/update its line (format, episode length if said). Started → next becomes current. One line per game; move it on status change, don't duplicate.

**Debrief** (series finished, dropped or paused; or a stream the user calls notable): one short message, skip what they already said:

1. What worked: moments enjoyed, what viewers responded to.
2. What stalled or dragged: editing load, episode count, pacing.
3. Against the plan: goal ladder, episode length, setup effort.
4. Make content with it again?
5. Anything that changes a general rule?

Save:

- Verbatim answers → dated note at end of `letsplay.md` (`### YYYY-MM-DD: <game> debrief`, "The answers as given.").
- Game → `gs interview-save "<name>" --record did --again … --notes …` (show existing answers, confirm before replacing `user` ones).
- General lessons → `taste.md` and, if a criterion changes, `letsplay.md` criteria; short, dated if reversing something.
- Status line → finished/dropped: off "current"; into "Played out" if spent, "Unfinished projects" if paused.
- Then `gs export-html`. Say in one line what was saved where.

## Interview flow ("Interview me")

- `gs interview-queue --limit 10`; batch of ~10, one game at a time, terse.
- Per game: what they enjoyed, what created friction, record (`did`/`would`/`maybe`/`no`); recorded/streamed → would they again. Pre-fill from project-memory rules (pre–Nov 2023 never recorded: ask only "would you"; console games last played 2023 or earlier → `no` without asking; idle incrementals → Orc Incremental's answers).
- Save each with `gs interview-save`; skip with `gs interview-skip`. Tag corrections → `gs tag-set … --source claude`. Not interested → stop; queue resumes later.
- After the batch: `gs export-html`; update `taste.md` if a signal is new.
