# VoidBox

## v2.10.0 (2026-12-20)

- **The frames follow the group during combat.** Someone who joins, leaves or
  changes place in the raid, and a pet that is summoned or dismissed, now
  shows on the frames right away instead of after the fight (requested on
  CurseForge). The game does not let addons move these frames in combat, so a
  departure leaves a gap and the frames are sorted again when combat ends. If
  a party becomes a raid during combat, your own subgroup stays on screen and
  the rest of the raid appears after the fight.
- **Fix: a frame could show one player and heal another.** When the raid order
  or the pets changed during combat, a frame could keep the old name, or show
  another pet, while clicks went to the new one.
- **Fix: pet frame left in disorder after a fight** in which a pet was
  summoned or dismissed.
- **Fix: "Keep groups together"** placed raid members by the subgroup of the
  next player in the raid list.
- **"Hide when solo"**: joining a group during combat now brings the frames up.
- **Tracked buffs: type a buff ID or name** (Buffs tab), for buffs whose ID is
  not the spell's; until now only a spell from the spellbook could be dropped
  (requested on CurseForge). The list shows the IDs.
- **WoW Forever: the new heals show in the HoT row.** Light's Vigil (reported
  on CurseForge), Wild Growth, Riptide, Oath of Light, Divine Aegis,
  Contingency Plan and Echo of Light were added by Forever and were not
  tracked.

## v2.9.1 (2026-12-04)

- **Fix: Prayer of Mending on WoW Forever.** The level 40 priest talent now
  shows in the HoT row, on the target and on each player it jumps to; before,
  none of its Forever spell IDs were known (reported on CurseForge).
- Retail 12.1.7 interface.

## v2.9.0 (2026-11-28)

- **Screen auras: "Target lacks my debuff".** A new option for "spell usable"
  auras: the aura stays hidden while your own debuff from that spell is on the
  target, so Rake or Rip only lights up when it is worth casting. Where the
  game hides target auras in combat (WoW Forever, Retail), the game itself
  hides the icon, so it works in combat too.
- **Fix: dragging screen auras into place.** While the Auras tab is open the
  previews now sit above every other frame, so raid frames, action bars or
  other addons can no longer take the click.
- **Fix: reopening the config on the Auras tab** now lets you move the auras
  straight away, without switching tabs first (Classic clients and WoW
  Forever).

## v2.8.2 (2026-11-27)

- **Fix: keyboard bindings on the backslash key.** A binding on `\` (alone or
  with a modifier) broke the hover bindings of every frame with a Lua error
  each time the mouse entered one (reported on CurseForge).
- **WoW Forever: hide the Boosted Rest debuff.** The bonus XP debuff is hidden
  from the frames by default; a new option in the Buffs tab shows it again
  (requested on CurseForge).

## v2.8.1 (2026-11-06)

- **Fix: adding a binding by "pick up, then click".** Clicking the drop zone
  of the add binding window (or a binding row) while holding a spell or a
  macro now drops it there, as dragging does; before, the click only cleared
  the choice. When the game does not say which spell is on the cursor,
  VoidBox now looks it up in the spellbook instead of binding a wrong spell.
- **Fix: "Hide exhaustion debuffs" on Retail and WoW Forever.** The option
  only worked on Burning Crusade Classic and Classic Era. The debuff row is
  now told to leave out Sated, Exhaustion and the like, in combat too.
- **Fix: Mexican Spanish** showed English wherever it has no translation of
  its own; it now falls back to Spanish (Spain).
- `/vb templatecheck` lists the recommended auras' spells your game version
  does not have, to check them after a patch.
- `/vb cursor`, typed while holding a spell, shows what VoidBox reads from the
  cursor (for drag-and-drop reports).

## v2.8.0 (2026-10-24)

Screen auras (Auras tab):

- **Recommended auras.** A new button under the auras list opens a window
  with a starter set for your class, one tab per talent spec plus "All
  specs". It opens on your spec (the tree with the most points) with its
  auras checked; those whose spell you have not learned yet are marked and
  come on once you learn it, and auras you already have are left out. All
  nine classes on Classic Era, TBC Anniversary and WoW Forever, and all
  thirteen on Retail, where the window opens on your specialization (spell
  IDs checked against each client's spell table).
- An aura can now count several spells as one: the mage's "Armor missing"
  is satisfied by any armor (Frost, Ice, Mage, Molten), Arcane Intellect by
  Arcane Brilliance, Mark of the Wild by Gift of the Wild.
- Recommended auras stay hidden until you learn their spell.
- **Aura groups.** Auras can be put in named groups (Group button in the
  aura's settings). While the Auras tab is open a handle above each group
  moves it as one block, and the mouse wheel on the handle makes the whole
  group bigger or smaller (50 to 200%). Recommended auras added together
  arrive in a group of their own. Exporting all your auras takes their
  groups along.
- `/vb spec` shows the talent points the addon reads and the detected spec.
- `/vb auradebug` lists each screen aura, how it is drawn and what it matches.

## v2.7.1 (2026-10-21)

- **Classic Era / Hardcore support (1.15.9).** VoidBox now loads on Classic
  Era and its Hardcore realms without "Load out of date AddOns".
- **Retail 12.1.5.** The interface number is updated, so Retail no longer
  shows VoidBox as out of date.

## v2.7.0 (2026-10-13)

Screen auras (Auras tab):

- **Conditions**: show an aura only in or out of combat, only in a group or
  a raid, only with a hostile target, or only while the spell is in range of
  the target. All of them work in combat on WoW Forever.
- **Focus and pet** can be watched, next to yourself and your target.
- **Duplicate** an aura to make a variant without setting it up again.
- **Share one aura** as text (Share button). Importing it adds it to your
  auras instead of replacing them.

## v2.6.0 (2026-10-04)

- **Screen auras: "spell usable".** Track = "A spell usable" shows the icon
  (or frame, disc, glow, sound) while a spell can be cast - enough energy for
  Shred, rage for a finisher, mana for a heal. Works in combat on WoW
  Forever, with the sound too. "Missing" shows it while the spell can NOT be
  cast.
- **Screen auras: "Only in form".** Any aura can be limited to one druid
  form, warrior stance and so on (e.g. Shred only in Cat Form).

## v2.5.0 (2026-10-04)

Screen auras (Auras tab), all drawn by the game so they work in combat on
WoW Forever too:

- **Countdown**: the time left in numbers on the icon.
- **Stacks**: the stack count, bigger, on icons and bars.
- **Bar display**: icon, name and a bar that empties as the aura runs out.
- **"Expiring" mode**: the aura only shows in its last seconds (1 to 60),
  to remind you to refresh a HoT or a buff.
- **Debuff types**: track "any debuff I can dispel", or Magic, Curse,
  Disease or Poison, on yourself or your target (button "+ Debuff type").
  On WoW Forever this is also the way to see debuffs on yourself in combat:
  Blizzard hides a debuff on you chosen by spell while in combat.

## v2.4.0 (2026-10-04)

- **New: export / import.** Profiles tab → Export gives one line of text with
  your profile, click bindings, tracked buffs and screen auras (pick which).
  Paste it with Import on another character, another game version or a
  friend's game. Import shows what the text contains before applying it,
  lists any macros (they run when you click, so only import from people you
  trust) and skips spells that do not exist in your game version.
- **Profiles are now per character.** Each character remembers its own
  profile; a new character gets its own copy of the last profile used, named
  after it, so its changes no longer affect your other characters (existing
  characters get one the first time they log in). A new Reset button puts a
  profile back to the default settings. Profiles can be
  renamed, new ones are named after the character by default, and the list
  shows each profile in the colour of the class that made it.
- **Fix: pet frame position on profile switch.** It stayed where the
  previous profile had it until a /reload.

## v2.3.0 (2026-10-03)

- **Hostile spells on the mouse wheel and keyboard bindings too.** Every
  binding can now have a hostile spell, not only mouse buttons. On WoW
  Forever (no secure snippets) keys and the opt-in wheel use macro
  conditionals: hostile *spells* work there, hostile macros do not, and a
  pinned rank casts the top rank when the key also has a hostile spell.

## v2.2.0 (2026-10-03)

- **New: hostile spells on mouse bindings (VuhDo style).** Each mouse
  binding (left, right, middle, buttons 4 and 5, with any modifier) can have a
  second spell or macro, cast instead when the clicked unit is an enemy - on
  the target, focus and target of target frames for example. The game picks
  the spell at click time, so it also works in combat on WoW Forever. Set it
  with the red box in the bindings list or in the add binding window.
  The mouse wheel and keyboard bindings will follow.

## v2.1.0 (2026-10-03)

- **Screen auras: show when missing.** Each aura can now be shown while the
  buff or debuff is absent (e.g. "remind me to recast this"), in combat too
  on WoW Forever and Retail.
- **Screen auras: glow.** An optional pulsing glow around the icon or drawing.
- **Screen auras: sounds in combat.** Sounds are now played by the game
  itself when the aura appears (or disappears, for "missing"), so they also
  work in combat on WoW Forever. The sound list changed (bell, warning, PvP
  flag); auras that used a removed sound now use the bell.

## v2.0.2 (2026-10-03)

- **New: hide Blizzard party/raid frames** (Appearance tab, off by default).
  Hides the default party and raid frames so they do not duplicate VoidBox.
  Applied out of combat; unchecking it brings them back after a /reload.
- **Fix: out of range fading for every class.** Classes without a healing
  spell (warrior, rogue, hunter...) and BCC now fade group members beyond
  about 40 yards with Blizzard's own group range check. In combat the range
  answer is hidden from addons; it is now handed straight to the frame, so
  fading also works there.

## v2.0.1 (2026-10-02)

- **Fix: pet frame hidden when playing solo.** The pet frame only appeared in
  a group, which left hunters and warlocks levelling alone without it. It now
  shows solo too, unless "Hide when solo" is checked.

## v2.0.0 (2026-10-02)

- **New: screen auras (Auras tab).** Pick a buff or debuff by name, ID or by
  dropping a spell, on yourself or your target, and VoidBox shows an icon or a
  drawing (frame or disc, in a colour of your choice) anywhere on screen while
  it is up, with an optional sound. Drag them into place while the tab is
  open. On WoW Forever the display keeps working in combat; the sound only
  plays out of combat there, except Clearcasting.
- The former Auras tab (exhaustion debuffs, tracked buffs) is now called Buffs.

## v1.22.5 (2026-10-02)

- **Fix: pet frame that could not select or cast on its pets.** A pet frame
  button created during combat (a pet summoned or revived mid-fight) never
  received its click bindings. They are now applied as soon as combat ends.

## v1.22.4 (2026-10-02)

- **Fix: HoT and DoT icons flickering and sliding sideways on the target of
  target box.** That box refreshed every 0.2 s and rebuilt its aura rows each
  time. The rows are now rebuilt only when the target of target changes.
- **Fix: more Lua errors targeting an enemy in a dungeon.** The role, dead
  and online checks on hostile units could hit secret values; they now fall
  back to safe defaults (no role icon for enemies).

## v1.22.3 (2026-10-01)

- **Fix: Lua error when targeting an enemy in a dungeon** (class colour).
  A hostile unit's class is secret there and could not be looked up. The
  target frame now shows enemies in red when their class is hidden.

## v1.22.2 (2026-09-30)

- **Fix: Lua error when targeting an enemy in a dungeon** with the separate
  target frame enabled. Hostile names are secret there and could not be
  shortened; they are now shown as the game gives them.

## v1.22.1 (2026-09-30)

- **Fix: no HoTs or shields on Burning Crusade Classic.** Higher ranks of
  Renew, Power Word: Shield, Rejuvenation and the like were not recognised
  because BCC was not treated as a client with ranked spells. Lifebloom,
  Prayer of Mending and Earth Shield are now tracked too.
- The bindings list now shows the spell's icon next to its name.

## v1.22.0 (2026-09-30)

- Eating/drinking indicator: while a group member eats or drinks, the food or
  drink icon shows in the middle of their frame (dead and offline icons keep
  priority). Works in the client's language on Retail, Burning Crusade
  Classic and Forever. Toggle in Appearance, enabled by default.

## v1.21.0 (2026-09-30)

- **Fix: dispellable debuff colours on Burning Crusade Classic.** The dispel
  schools a character can remove are now read from the spellbook, as on
  Forever, instead of a Retail specialisation table. A paladin with Cleanse
  now sees Magic as well as Disease and Poison.
- **Fix: no dispel border on Forever.** Forever hides every aura from addons
  in combat, so the frame border could not be coloured. The client now draws
  it: a hidden aura container limited to debuffs you can dispel tints a ring
  around the frame with the debuff's colour (green for poison, brown for
  disease...), in combat too. Technique as used by Forever Unit Frames.
- New `/vb dispeldebug` command listing the known dispel spells, the schools
  they cover, the state of the dispel border, and the debuffs (with their
  dispel type) on you, your target and your party when they are readable.
- **Fix: incoming heals never visible.** The green incoming-heal bar had no
  width and was drawn at zero size. It now spans the health
  bar and is clipped at its right edge.
- New `/vb healdebug` command watching incoming-heal data for 20 seconds
  (availability of the API, value returned, whether the green bar is shown),
  to diagnose missing incoming heals.

## v1.20.1 (2026-09-29)

- **Fix: configuration window closing when the spellbook is opened** on
  Classic clients (Forever, Burning Crusade Classic). Escape still closes it.

## v1.20.0 (2026-09-28)

- Optional independent target/focus frame (disabled by default), available in
  Appearance. Target, target of target and focus boxes can be enabled separately;
  only Target is selected initially. Uses existing click-cast bindings and
  appearance settings, including for units outside the party. Tracks changes
  in combat and hides missing units without moving the remaining boxes.
  Position and selected boxes are saved per profile. Unlock frames and drag
  its handle to move it. Remains available when group frames are hidden solo.
  Hostile targets retain full opacity; healing-range dimming applies to
  assistable units in these boxes.
  Choose a horizontal or vertical layout independently of the group frames;
  the selection is saved per profile and defaults to horizontal.
- Compact target/focus options: box selection on one row, orientation on the
  next, with contextual help available from the question-mark tooltip.

## v1.19.2 (2026-09-27)

- **Fix: keyboard bindings staying global on compatible Forever clients.**
  Secure script support is now detected by executing a small handler rather
  than checking whether `loadstring_untainted` is exposed to addons. Clients
  that support secure handlers use bindings active only while hovering a
  VoidBox unit frame, releasing them when the cursor leaves. The existing
  fallback remains available for clients where secure scripts cannot run.

## v1.19.1 (2026-09-27)

- **Fix: unrelated buffs appearing in the HoT row on Forever**, such as
  Find Herbs on a paladin. Finding no matching healing/protection spells in
  the character's spellbook no longer disables the aura filter. Built-in
  HoTs/protection buffs and explicitly tracked buffs remain allowed, with
  learned ranks still added automatically. Confirmed in-game on the affected
  paladin.

## v1.19.0 (2026-09-27)

- **First Burning Crusade Classic Anniversary support** (Interface 20506,
  added to the `.toc`). This is a first cut, not yet confirmed in-game by the
  author - please report bugs on CurseForge.
    - Core frames, health/power bars and click-casting use the same secure
      templates and defensive API fallbacks already shared with Retail and
      WoW Forever, so they are expected to work out of the box.
    - HoT tracking: the multi-rank matching added for Forever in v1.18.3 (a
      spell keeps one localized name across every rank, only rank 1 tends to
      share the modern ID) now also applies to BCC Anniversary and any other
      client without the unified Dragonflight+ aura API
      (`VB.hasRankedSpellbook`, generalized from `VB.isForever`).
    - **Known gap:** dispel-highlight border colors depend on Dragonflight+
      APIs (`C_CurveUtil`, `C_UnitAuras.GetAuraDispelTypeColor`) that BCC
      Anniversary does not have, so the feature is unavailable there for now
      rather than showing wrong colors. The range-check spell is picked from
      the Retail candidate list and self-verified before use, so it is simply
      left unset (no range check) when none of those spells exist on BCC.

## v1.18.3 (2026-09-26)

- **Fix: a HoT rank learned mid-session did not show in the HoT row until a
  `/reload`** (e.g. Regrowth rank 2 bought from the trainer on Forever).
    - The row only accepts the ranks found in the spellbook, and that list was
      rebuilt on `LEARNED_SPELL_IN_TAB`, an event modern clients (Forever
      included) no longer fire. It is now also rebuilt on
      `LEARNED_SPELL_IN_SKILL_LINE` and `SPELLS_CHANGED`.
    - Bursts are coalesced into one rebuild a second later, and frames are only
      refreshed when the list actually changed (druids fire `SPELLS_CHANGED` on
      every shapeshift).

## v1.18.2 (2026-09-24)

- **Fix: the debuff (DoT) and HoT icon size sliders often did nothing.**
  Reported on CurseForge.
    - Icons were silently capped at a third of the frame height (18px at 100%)
      while the sliders went up to 30, and the debuff default (21) was already
      above the cap. The cap is gone: frames now grow to fit bigger icons, like
      they do for a taller mana bar.
    - With the client's native aura rows (Forever, Retail 12.1+), icons were
      sized once when created, so a new size only showed after a `/reload`.
      Existing icons are now resized immediately.
    - One-time migration: stored sizes are set to what was actually displayed,
      so nothing changes on screen at update. The debuff default is now 18,
      the size it always showed at 100%.

## v1.18.1 (2026-09-24)

- **Fix: the Follow action said "Unknown unit".** `/follow` is a plain slash
  command that hands its text straight to `FollowUnit()`: unlike `/assist` it
  does not understand `[@mouseover,exists]`, which it took as a unit name. The
  macro is now `/follow mouseover`.

## v1.18.0 (2026-09-24)

- **New click-cast action: Follow.** Bound to a click, key or wheel, it follows
  the player under the cursor (`/follow [@mouseover,exists]`).
    - Always a macro: WoW has no secure "follow" action type, unlike Assist
    - Localized: English default, French and German, like the other actions

## v1.17.0 (2026-09-24)

- **New click-cast action: Resurrect.** Requested on CurseForge. Bound to a
  click or key, it resurrects the dead unit under the cursor with the right
  spell for your class, using a battle res when you are in combat.
    - Built as a `@mouseover` macro:
      `/cast [@mouseover,dead,combat] <battle res>; [@mouseover,dead,nocombat] <res>`.
      Spell names are resolved from spell IDs at runtime, so it works in every
      locale; a class with no known res spell simply gets no action
    - Where a class' only res works in and out of combat (Rebirth, Raise Ally,
      Soulstone) it is used for both clauses
    - Forever: rank 1 IDs are resolved to the shared name, so the highest known
      rank is cast. Druids use Forever's own out-of-combat "Revive" (ID 437138,
      not the Retail one) and Rebirth in combat
    - Re-applied with the other bindings when spells or talents change
    - New `VB:IsSpellKnownByID()` in Compat.lua, shared with Forever.lua's
      dispel detection
    - Not available on the opt-in mouse wheel fallback: that gate stops on a
      dead unit, which is what a resurrect needs
    - Forever has no warlock entry: Soulstone Resurrection is not a spellbook
      spell there (it comes from the Soulstone item)
    - New `/vb rezdebug` command: dumps, in the copyable spell window, what
      the client says about each candidate res spell, the macro that was
      built and the whole spellbook. Handy to report a class that gets no res
    - Localized: English default, French and German (other locales fall back to
      English, like the other action names)

## v1.16.0 (2026-09-24)

- **Mana bar height slider** (Options tab, 2-12, default 4), next to the "Show
  mana bar" checkbox. Requested on CurseForge. The `powerBarHeight` setting
  had existed but the layout used a hard-coded 4px and never read it.
    - A taller bar grows the frame instead of shrinking the health bar: the
      aura rows are laid out from the top of the health bar, and the HoT row
      would otherwise overflow onto the mana bar. At the default height frames
      are unchanged.
    - Core's grid layouts (group, tank, pet) recomputed the frame size on their
      own; they now share `VB:GetFrameSize()` with the buttons, so taller
      frames do not overlap.
    - Localized in all 11 supported locales.

## v1.15.0 (2026-09-23)

- **Options to hide names and/or health %** (Options tab). Requested on
  CurseForge. The `showName`/`showHealth` settings had existed for a long time
  but were wired to nothing: no checkbox, and rendering never read them.
    - Hiding health % keeps "Dead" and "Offline", which are states, not health
    - With health % hidden, names get its space and are truncated less
    - Applies to group, tank and pet frames at once
    - Localized in all 11 supported locales
- Config window is 60px taller: the Options tab was already full on Forever.

## v1.14.1 (2026-09-23)

- **Fix: pet frames kept old click-cast bindings after they were changed.**
  Pet buttons only received their bindings when created, and
  `ApplyClickCastingsToAllFrames` walked group and tank buttons only. Replacing
  a macro binding with a spell left the pet frame on the old macro until a
  `/reload` - e.g. a targetless `/use Heal` that went to the player through
  auto self-cast. Pet buttons are now updated with the others.
- The debuff/HoT/dispel display toggles now refresh pet frames too.

## v1.14.0 (2026-09-23)

- **Fix: Alt+Left (and any non-default combo) bound to Target did nothing.**
  Blizzard's `SecureUnitButton_OnClick` (Retail 10.0+, Forever) drops a
  `type=target`, `menu` or `togglemenu` click unless its own click-binding
  profile has a matching interaction on that exact button and modifiers. The
  default profile only has plain Left (target) and plain Right (menu), so every
  other Target binding was silently discarded - on mouse and on modified
  keyboard keys alike. Target now goes through `/target [@mouseover,exists]`
  on anything but plain Left; macros are not subject to that check. Menu on
  non-default combos is still dropped (no macro can open the unit menu).
- **Mouse wheel bindings on Forever, opt-in** (Options tab, off by default).
  Without secure snippets the wheel cannot be bound on hover, only globally.
  The global binding goes through a gate macro: a `/stopmacro` line that stops
  unless the unit under the cursor is a living friendly unit, then the action
  itself. When it stops, the swallowed camera zoom is replayed (plain wheel
  only; modified wheels have no default action).
    - Filter is `[@mouseover,help,nodead]`, not `[party]`/`[raid]`: in-game
      probing (`/vb debugwheel`) showed party and raid evaluate false on
      Forever in combat even over a group member, which stopped every wheel
      cast in combat. Trade-off: friendly players and NPCs outside the group,
      and your own 3D model, also take the cast when under the cursor.
    - The action is written into the gate rather than `/click`ing another
      macro button: a macro started from inside a macro does not run, which
      silently dropped a first version's Target. Pinned ranks `/click` a
      `type=spell` proxy, which is not a macro.
    - The zoom is replayed from an addon hook, not from a `/run` line: since
      10.1 any `/run` in a macro triggers Blizzard's "allow custom scripts"
      warning. The gate's last line `/click`s a marker button, so the hook
      knows the action ran from the secure macro engine itself. Re-evaluating
      the conditions from addon code with `SecureCmdOptionParse` disagreed in
      combat, where unit identity is hidden from tainted code, and zoomed on
      top of the cast.
    - Menu has no macro form, so a wheel bound to Menu stays unbound
- The Forever login notice now says wheel bindings are off unless enabled.
  Localized in all 11 supported locales.

## v1.13.0 (2026-09-22)

- **Tracked buffs**: pick any spell to watch in the HoT row, e.g. a druid
  tracking Thorns. Requested on CurseForge.
    - Drop a spell from the spellbook into the new list in the **Auras** tab
      (formerly "Debuffs"; the Sated/Exhaustion option is still there).
    - Shown in the HoT row alongside the built-in heals, and like them only
      when you cast it (server-side PLAYER filter). The row holds 4 icons,
      shared between HoTs and tracked buffs.
    - Stored per class, like click-castings.
    - Every rank counts: the list stores the dropped spell, and on Forever
      each rank the character knows is collected from the spellbook by name.
      Dropping another rank of a spell already listed is ignored.
    - Works on both aura paths: AuraContainer (candidate spell IDs) and the
      legacy Lua path (`IsHealBuff`).
    - Localized in all 11 supported locales.

## v1.12.3 (2026-09-22)

- **`/vb debugmouseover` fixes and a ground-truth check.** A first pass only
  hooked frames that already existed when the command was toggled, so a party
  member's frame created afterwards went unwatched - explaining an
  inconclusive first test (UPDATE_MOUSEOVER_UNIT fired correctly for the
  player's own frame, with no data for anyone else). The hook now attaches
  once at frame creation instead, so it is never missed.
    - `CombatLogGetCurrentEventInfo` does not exist on Forever, so there is no
      combat log to read for "who actually got healed". Instead, shortly after
      every player cast, the tool re-reads HELPFUL|PLAYER auras on every
      displayed unit and reports which one now carries the spell just cast -
      the same mechanism VoidBox's own aura rows already rely on.
    - Fixed a filter-string mismatch (`"HELPFUL|PLAYER"` where `VB:GetAuras`
      expects space-separated `"HELPFUL PLAYER"`) caught before it shipped.

## v1.12.2 (2026-09-22)

- **Diagnostic for a reported bug: keyboard click-casting heals the player
  instead of the hovered party member.** The fallback keyboard path (needed
  because secure snippets are dead on Forever - see debugsnippets) casts via
  `/cast [@mouseover,exists,nodead][] <spell>`. The trailing `[]` is an
  unconditional fallback: if the client's "mouseover" unit token never
  resolves to the hovered VoidBox frame, the cast silently falls through to
  the current target, or self for a self-castable HoT - matching the report
  exactly ("works if I preselect the target").
    - Added `/vb debugmouseover`, which hooks OnEnter/OnLeave on VoidBox's own
      frames (read-only, does not touch secure state) alongside
      UPDATE_MOUSEOVER_UNIT, so whether the client's mouseover token actually
      follows the mouse onto our frames can be checked directly instead of
      guessed at.

## v1.12.1 (2026-09-21)

- **Downranking now covers keyboard bindings on Forever**
    - Secure snippets are confirmed dead on build 69913 by real execution
      (`_onattributechanged` and `SecureHandlerExecute` both fail inside
      RestrictedExecution with `loadstring_untainted` nil), so keyboard bindings
      use the global-override fallback, whose `@mouseover` macro only takes
      spell names and cannot express a rank.
    - A pinned rank on that path is now cast by ID through the proxy's `spell`
      attribute with `unit = "mouseover"`, the same CastSpellByID route mouse
      bindings use. Top-rank bindings keep the macro.
    - Trade-off for pinned ranks only: no fallback to the current target when
      nothing is hovered, and "auto-target on cast" does not apply.
    - Retail, and Forever once snippets work again, keep the hover-scoped proxy
      path unchanged; it already cast pinned ranks by ID.
- Corrected a misleading comment: setting a snippet attribute succeeds even on a
  build where snippets cannot run, so that `pcall` cannot detect a broken
  snippet engine. Detection stays the `loadstring_untainted` check.
- Added `/vb debugsnippets`, which makes the client actually execute two secure
  snippets. Run it after client patches: two passing lines mean the snippet
  path can come back.

## v1.12.0 (2026-09-21)

- **Downranking (Forever/Vanilla)**: drag a lower rank from the spellbook onto a
  click-cast slot and that exact rank is cast
    - Vanilla ranks are separate spells (Rejuvenation rank 1 is 774, rank 2 is
      1058). Bindings used to resolve the dragged spell ID to its bare name,
      which always casts the top rank, so the rank was captured then thrown away.
    - Only a rank lower than the best one known is pinned (`rankLocked`); it is
      cast by numeric ID through the secure template's CastSpellByID path, so no
      localized "(Rank N)" parsing is involved
    - A top-rank binding stays name-based and follows the player up when the
      next rank is learned
    - The config list, the frame tooltip and the drop zone show
      "Rejuvenation (Rank 1)" for pinned ranks and "Rejuvenation (Rank max)" for
      top-rank bindings. The word for "rank" comes from the client's own
      subtext; only "max" is translated.
    - Known limit: keyboard bindings on Forever go through @mouseover macro
      text, which only takes names, so pinned ranks are reliable on mouse
      bindings only
- **Spell inspector** (debug): `/vb spelllog` opens a copyable window logging
  every spell cast and every spell picked up on the cursor (ID, name, rank
  subtext, spellbook entry, link); `/vb spellranks <text>` lists every
  spellbook rank matching a name. Registers no events while closed.
- Localized the Forever login notice, both secure-snippet warnings and the
  "max" rank word in all 11 supported locales

## v1.11.0 (2026-09-20)

- **Aura rows now render through native AuraContainers, and work in combat again**
    - Addon code cannot read auras once they go secret: the index walk and
      `GetAuraSlots` raise, `GetUnitAuras` returns nothing, and per-spell
      lookups answer nil (healing HoTs report secrecy level 2). Drawing auras
      from data we read was a dead end on Forever.
    - `AuraContainer` (12.1+) is the sanctioned way round it: VoidBox declares a
      filter and styles the buttons the client hands it, and never touches the
      aura data. The client does the tracking, filtering, sorting and rendering.
    - Debuffs use `HARMFUL`; HoTs/shields use `HELPFUL|PLAYER`, so our own casts
      are separated server-side instead of reading `aura.sourceUnit`
    - Dispel colouring moves to `AddDispelTypeTexture` with VoidBox's existing
      allow-list as the colour map, and stack counts to `SetApplicationCount`
    - Cooldown sweeps keep ticking in combat, which the old path could not do
    - New `AuraContainers.lua`. Clients without the intrinsic frame type (Retail
      before 12.1) keep the previous Lua path unchanged.
    - The HoT row is narrowed to actual heals with `candidateFilters.includeSpellIDs`,
      fed by a spellbook walk that picks up every rank this character knows
      (a level-60 Rejuvenation is not spell 774). Unfiltered rather than empty
      if the walk finds nothing.
    - Rows are centred by shrink-wrapping each container to its frame count,
      which stays readable in combat even while the auras themselves are secret
    - Known change: the "+N other healers' HoTs" indicator and the frame-level
      dispel border are inactive on the container path; dispel now shows as a
      coloured border on the debuff icon itself.
- Added `/vb debugcontainer` to probe AuraContainer support on any client

## v1.10.3 (2026-09-20)

- **Fix: no HoT icon when the healed unit is in combat**
    - The HoT row picked its path from `InCombatLockdown()`, which is the
      PLAYER's combat state and says nothing about a given unit's auras. A unit
      already in combat has secret auras, so name/ID matching returned false for
      every aura and no icon was drawn, while the server-filtered path that
      would have worked was never taken.
    - Mine-vs-others is now split by the server-side `PLAYER` filter instead of
      comparing `UnitGUID(aura.sourceUnit)`, a field that turns secret in combat
    - `RAID`/`RAID_IN_COMBAT` are tried in turn, since each yields nothing in the
      other combat state
    - Identity filtering is applied only while the fields are readable; under
      secrecy the server filter is taken as-is rather than dropping every icon
- **Known limitation on Forever:** no aura can be read in combat. Enumeration
  raises (`GetAuraDataByIndex`, `GetAuraSlots`), `GetUnitAuras` returns nothing
  and targeted lookups answer nil - healing HoTs report secrecy level 2. Debuff
  icons, HoT icons and dispel highlighting are therefore empty in combat. A
  one-time chat notice now explains this instead of looking like a fault.
- Added `/vb debugauras [unit]`: probes GetUnitAuras per filter, raw
  GetAuraDataByIndex and GetAuraSlots side by side, with readability and
  `IsHealBuff` per aura. Defaults to a grouped ally rather than the target.

## v1.10.2 (2026-09-20)

- **Fix: HoT/shield icons appeared only in combat on Forever**
    - The out-of-combat row filtered auras against the Retail spell ID table.
      In Vanilla every rank has its own ID and only rank 1 matches Retail, so a
      level-60 Rejuvenation or Renew was skipped; the in-combat row has no ID
      filter (it uses the server-side RAID_IN_COMBAT filter), hence icons that
      showed in combat and vanished out of it.
    - ID and name matching are now one shared `VB:IsHealBuff()` used by both the
      aura row and `UnitHasHealBuff`, instead of only the latter
    - The HoT name table is rebuilt at PLAYER_ENTERING_WORLD too, in case spell
      data was still uncached at login

## v1.10.1 (2026-09-20)

- **Fix: "Auras cannot be accessed when secret while tainted by 'VoidBox'"**
    - Once the aura system goes secret, `C_UnitAuras.GetAuraDataByIndex` raises
      instead of returning nil, which killed `UpdateAuras` on every `UNIT_AURA`
    - All aura reads now go through a single `VB:GetAuras()` helper built on
      `C_UnitAuras.GetUnitAuras` (always callable; only the fields turn secret),
      with a pcall-guarded index walk as fallback for older clients
    - Added `VB:AurasAreSecret()` (`C_Secrets.ShouldAurasBeSecret`) and
      `VB:HasAuraAPI()`
    - HARMFUL auras are read once per refresh instead of twice

## v1.10.0 (2026-09-20)

- **World of Warcraft: Forever support** (project "Camelot", 1.60.x, interface 16001)
    - TOC now declares `## Interface: 16001, 120000` so one package loads on both
      Forever and Retail/Midnight
    - New `Forever.lua` compatibility module, inert on Retail
    - `GetSpecialization` / `GetSpecializationInfo` are gone on Forever; spec
      lookups now go through `C_SpecializationInfo` with a nil-safe shim
    - Every `RegisterEvent` is filtered through `C_EventUtils.IsEventValid`
      (an unknown event aborts the whole file on Forever)
    - Dispel highlighting: Vanilla has no specs, so dispel schools are read from
      the spellbook (Dispel Magic, Cleanse, Purify, Remove Curse, Abolish Poison, ...)
    - Range check uses Vanilla rank-1 spell IDs per class, filtered through
      `C_Spell.DoesSpellExist`
    - HoT/shield detection matches by localized spell name so every Vanilla rank
      of Rejuvenation / Regrowth / Renew / Power Word: Shield is recognised
    - Click-casting: when `loadstring_untainted` is missing, secure snippets
      cannot compile. Keyboard bindings fall back to global override bindings on
      `@mouseover` proxy buttons; mouse click-casting is unaffected, scroll-wheel
      bindings are disabled on that path

## [v1.7.3](https://github.com/VoiD911/VoidBox/tree/v1.7.3) (2026-03-24)
[Full Changelog](https://github.com/VoiD911/VoidBox/commits/v1.7.3) [Previous Releases](https://github.com/VoiD911/VoidBox/releases)

- v1.7.3 - Class/spec-specific dispel highlight filtering  
    - Dispel border now only highlights debuffs YOUR class/spec can dispel  
    - Dynamic ColorCurve rebuilt on login and spec change  
    - Priest: Magic + Disease (all specs)  
    - Druid: Curse + Poison (all), +Magic (Resto)  
    - Paladin: Disease + Poison (all), +Magic (Holy)  
    - Shaman: Curse (all), +Magic (Resto)  
    - Monk: Disease + Poison (all), +Magic (Mistweaver)  
    - Evoker: Poison (all), +Magic (Preservation)  
    - Mage: Curse only  
    - Non-dispel classes: no border shown  
    - Debuff icons still show ALL debuffs (bleeds, etc.)  
    - No new config option needed - works automatically  
