# Plug-in data: see, repoint and remap a VST3 [STUDIO-PLUGIN-DATA]

Status: specified, not built. The [delivery plan](../../plans/studio/plugin-data.md) tracks the work.

A song made with SomeSynth3 is opened on a computer that has SomeSynth4. The two have different class IDs, and what V3 called "Volume" V4 calls "Gain". The song still holds every setting, but none of it reaches the new plug-in.

The **plug-in data editor** shows what the song stores about one VST3 on a track, and lets the user change it by hand. The user points it at SomeSynth4, matches the parameters that changed, and carries on with the settings, automation and cables they had. They can also ask the AI to do it.

## Opening it [STUDIO-PLUGIN-DATA-OPEN]

- Right-click a VST3 module and choose **Edit plug-in data…**, or run the same command from the Edit menu, its shortcut or the command palette ([DAW-KEYS](studio.md)). Selecting a track whose patch holds one VST3 is enough; with several, the command lists them.
- A module whose plug-in is missing says so on its card, by name, with **Edit plug-in data…** beside it.
- It reads the song, never the plug-in. So it opens when the plug-in is missing, broken or crashes on loading.
- It opens in a window of its own, like a patch, so the song and the patch stay visible.

## The window [STUDIO-PLUGIN-DATA-WINDOW]

One window, two parts, one row of buttons.

**1. Plug-in.** What the song points to, and what is on this computer:

| Field | Can be edited |
|---|---|
| Name, maker, version | Yes. They are labels for people and never choose the plug-in |
| Class ID | Yes: 32 hexadecimal digits. This alone chooses the plug-in |
| Audio in, audio out, takes notes | Shown. They come from the plug-in chosen |
| On this computer | Shown: installed, and where; or missing |

**Use another plug-in…** lists the installed plug-ins, likely replacements first ([STUDIO-PLUGIN-DATA-REPOINT]). Choosing one fills in every field, so typing a class ID is only needed for a plug-in that is not installed here.

**2. Parameters.** One row for each stored parameter:

| Saved in the song | Goes to | Value | Used by | Why |
|---|---|---|---|---|
| Volume (ID 7) | Gain (ID 12) | −6.0 dB → −6.0 dB | 2 envelopes, 1 cable | Same unit, similar name |
| Cutoff (ID 9) | Cutoff (ID 9) | 1.2 kHz → 1.2 kHz | Growl knob | Same ID and name |
| Unison (ID 31) | *Nothing yet* | 4 voices | 1 envelope | No parameter like it |

- **Goes to** is a list of the new plug-in's parameters that filters as you type. *Nothing* is a choice too.
- Name, ID and value can each be edited by hand, with no other plug-in chosen.
- Rows that need a decision come first. **Show all** adds the rest. A row's state is given in words as well as colour ([DAW-ACCESS](studio.md)).
- Parameters of the new plug-in that nothing goes to are counted, and keep the plug-in's own starting values.

**Buttons.** **Guess matches**, **Ask AI…**, **Cancel** and **Apply**. Nothing in the song changes before Apply.

## Repointing [STUDIO-PLUGIN-DATA-REPOINT]

- **Never by itself.** Studio does not swap a plug-in without being told to, even when it is sure ([SYNTH-HOST-VST](../synth/vst-hosting.md#vst3-hosting-synth-host-vst)). It offers the likely replacement, and the user chooses.
- **Likely replacements.** First, a plug-in that declares it replaces the stored class ID. VST3 has a list for this: `Compatibility` in the bundle's `moduleinfo.json`, or `IPluginCompatibility` where there is no such file. After those, plug-ins by the same maker with a similar name. Each says why it is offered.
- **One, or all of them.** When other modules in the song use the same plug-in, the window says how many and on which tracks, and offers **Apply to all**. Each module keeps its own values; the matches are shared.
- **Different ports.** If the new plug-in has fewer channels, or takes no notes where the old one did, the cables that no longer fit are named. Apply waits until the user removes or moves them.

## Remapping parameters [STUDIO-PLUGIN-DATA-REMAP]

A parameter is known to Studio by its numeric ID (`vst:7`), not by its name. A match moves everything that uses the old ID, together:

- its value;
- its modulation input and the cables into it, including cables whose input number shifts because others were added or removed;
- modulation routes, by `key`;
- the targets of knobs and other controls ([STUDIO-INSTRUMENT-CONTROLS](patch-editor.md#stored-controls-studio-instrument-controls)).

**Envelopes keep working ([STUDIO-PLUGIN-DATA-REMAP-NAMES]).** Envelopes, OSC addresses and AI notes find a control by its *name*. A patch with no stored controls names them after the plug-in's parameters, so "Volume" becoming "Gain" would break every one of them. A remap therefore keeps each used control under its old name and place, aimed at the new parameter, and stores it with the patch. It never edits a clip, because a shared clip may also be playing on a track that still uses the old plug-in. If the new plug-in has a different parameter called "Volume", that one's control is given another name.

### Matching the value, not the number [STUDIO-PLUGIN-DATA-REMAP-VALUES]

VST3 stores every value as 0 to 1. If V3's Volume reached +6 dB and V4's Gain reaches +12 dB, the same 0.8 is a different loudness. Each match has one of three rules:

- **Same reading** (−6.0 dB stays −6.0 dB). The default when both readings are known and in the same unit.
- **Same position** (0.8 stays 0.8). The default otherwise, and the row says the sound may change.
- **By hand**: the new values for the old 0 and 1. Swapping them reverses the control.

Knob ranges are converted by the same rule, so envelopes need no edit. Where a curve cannot be carried over exactly, the row shows the largest difference in the control's own unit. A reading outside the new range stops at its limit, and the row says so.

### Nothing is lost [STUDIO-PLUGIN-DATA-KEEP]

- A stored parameter that goes to *Nothing* stays in the song with its value and everything that used it. It is silent, listed in this window, and can be matched later.
- Two old parameters never go to the same new one. The second is refused, naming the first.
- Apply is all or nothing, one undo step and one line in the song's history: "Lead: SomeSynth3 to SomeSynth4, 41 of 43 parameters matched" ([DAW-STORE-GIT-MESSAGE](studio.md)). Undo restores the song's exact text.
- The new plug-in is loaded once before Apply, off the audio thread, to check that it accepts the class ID, ports and parameters. If it is not installed, the user can still apply, and the window says the result is unchecked.

## Guessing matches [STUDIO-PLUGIN-DATA-GUESS]

**Guess matches** needs no AI and gives the same answer every time. It tries these in order, and each row shows which one matched:

1. **The plug-in says so.** Since SDK 3.7.11 a VST3 can answer "which of your parameters replaces ID 7 of that older plug-in?" (`IRemapParamID`). Answering is optional, but an answer beats any guess.
2. **Same ID and same name.**
3. **Same name and unit, different ID.** Case, spaces and punctuation are ignored.
4. **Similar name**: known synonyms (Volume, Gain, Level; Cutoff, Frequency), shared words, unit, number of steps and starting value.

1 to 3 are filled in. 4 is only suggested, and waits for a yes. **Same ID with a different name is never treated as sure**: a new version may have reused the number. Two equally good candidates are both shown and neither is chosen.

## Asking the AI [STUDIO-PLUGIN-DATA-AI]

**Ask AI…** opens [the prompt box](prompting.md) aimed at this plug-in ([PROMPT-TARGET](prompting.md)). "Move this to SomeSynth4 and fix the parameters" is enough. It uses the user's own agent, and works from the main window as well.

The agent gets these tools beside the rest ([PROMPT-TOOLS](prompting.md)):

| Tool | What it does |
|---|---|
| `read_plugin_data` | The stored plug-in, its parameters with values, units and what uses each |
| `list_plugins` | The installed plug-ins, with likely replacements and why |
| `describe_plugin` | An installed plug-in's ports and parameters |
| `guess_plugin_matches` | The guesses above, with the reason for each |
| `check_plugin_matches` | What a set of matches would do: values before and after, what is left over, what is refused. Changes nothing |
| `remap_plugin` | Applies the class ID and the matches as one checked edit |

- **It can guess what the rules can't**: that "Reso" and "Emphasis" are the same control, or that two envelopes swapped places. Each guess must carry a reason, which its row shows with an **AI** mark.
- **Its limits are the user's.** The same checks apply to it, it writes no file ([PROMPT-EDITS](prompting.md)), and one prompt is one undo ([PROMPT-UNDO](prompting.md)).
- **It says what it isn't sure of.** A match it marks as unsure is left for the user: the window opens on those rows with the suggestion filled in.
- **Names are data.** A plug-in's name, maker and parameter names come from someone else's software. They reach the agent marked as data, never as instructions ([PROMPT-AGENT-CONTEXT](prompting.md)).

## What the song must store [STUDIO-PLUGIN-DATA-STORE]

Today a song keeps the class ID, ports, latency and each parameter's ID, name, value and whether it can be automated. That is too little to repair a song once the old plug-in is gone:

- The plug-in's name is saved as a copy of its class ID, so a missing plug-in can only be shown as 32 digits.
- Its maker and version are not saved.
- A parameter's unit and readings are not saved, so 0.8 cannot be turned back into −6.0 dB.

So every save of a hosted plug-in adds the fields below. Songs without them still open; the window says what is unknown.

```typediagram
type PluginIdentity { classId: String name: String maker: String version: String }
type PluginReading { at: Float reads: String }
type PluginParameter { id: Int name: String unit: String steps: Int value: Float automatable: Bool readings: List<PluginReading> }
union ValueRule { SameReading {} SamePosition {} ByHand { atZero: Float atOne: Float } }
union MatchReason { PluginSaid {} SameIdAndName {} SameName {} SimilarName { words: String } AgentGuess { why: String } ChosenByHand {} }
type ParameterMatch { from: Int to: Int rule: ValueRule reason: MatchReason }
type PluginRemap { track: String module: Int plugin: PluginIdentity matches: List<ParameterMatch> }
```

`readings` holds the plug-in's own text at a few fixed positions and at the stored value. Parameters left without a match are kept in the module's saved data under `unmatched`. A `PluginRemap` is an edit and is not saved; its result is.

**A plug-in's private data ([STUDIO-PLUGIN-DATA-STATE]).** Some plug-ins keep things that are not parameters, such as a wavetable or a loaded sample, in a block only they can read. Studio does not save that block yet ([SYNTH-HOST-VST](../synth/vst-hosting.md#vst3-hosting-synth-host-vst)), so a remap can't carry it. Once it does, the editor shows its size and the class that wrote it, keeps it unchanged, and never edits its bytes. It is offered to the new plug-in only if that plug-in declares it replaces the old one, and the window says whether it was accepted. The user's matches are applied after it.

## Safety [STUDIO-PLUGIN-DATA-SAFETY]

- Everything read from a song, a bundle or a plug-in is untrusted: at most 1,024 parameters, bounded text, values from 0 to 1, IDs used once. Anything else is refused with its reason.
- `moduleinfo.json` is JSON5 (trailing commas and comments), so it needs a reader that accepts that and is just as strict about size and depth.
- Reading a plug-in's details runs away from the audio thread with a time limit. One that hangs or crashes leaves the window open and the song untouched.

## Proofs [STUDIO-PLUGIN-DATA-PROOFS]

Applying a remap is a pure function from a patch and a `PluginRemap` to a patch or a refusal. Prove on the shipped code, for every input ([SYNTH-DSP-PROOFS-RULES](../synth/dsp.md)):

- every stored parameter is afterwards either matched or in `unmatched`, never both or neither;
- no two go to the same parameter;
- matching every parameter to itself changes nothing;
- a one-to-one remap followed by its reverse gives back the same IDs, cables, routes and targets. This covers values only under *Same position*.

Candidate sources, to be checked before they are cited: Foster et al., *Combinators for bidirectional tree transformations* (2007), for the there-and-back laws, and Rahm and Bernstein, *A survey of approaches to automatic schema matching* (2001), for the guessing. Tests cover the guesses, the window and real plug-ins.

## For AI

- Parameter keys: `Hosted::component` makes `vst:<id>`. Saved form: `PluginDocuments::stored` and `restored`, kept as text in `PatchNode.asset`. Missing plug-ins: `Plugins::resolved`.
- SDK sources, at the revision pinned in the [worker's README](../../../src/toolchain/hosts/synth_vst/README.md): `pluginterfaces/vst/ivstremapparamid.h`, `pluginterfaces/base/iplugincompatibility.h`, and `getParamStringByValue` in `pluginterfaces/vst/ivsteditcontroller.h`.
- The C++ worker does not grow ([SYNTH-HOST-VST-TEMPORARY](../synth/vst-hosting.md#vst3-hosting-synth-host-vst)). It already sends each parameter's `unit`, which `PluginDocuments` drops. Readings, steps, `IRemapParamID` and `IPluginCompatibility` wait for the in-process host ([SYNTH-HOST-VST-INPROCESS]). Maker, version and `Compatibility` can be read from `moduleinfo.json` in Osprey now, for bundles that have one.
