# Plug-in data plan [STUDIO-PLUGIN-DATA]

Spec: [plugin-data.md](../../specs/studio/plugin-data.md). Nothing is built yet. The steps are in build order, and each one leaves something that works. Steps 1 to 4 need nothing new from Osprey or the VST3 worker, which does not grow.

## 1. Save enough to repair a song

Do this first: a song saved without these details can't get them back once the old plug-in is gone.

- [ ] Test first: a song whose plug-in is missing names it. Today `PluginDocuments::stored` saves the class ID as the name [STUDIO-PLUGIN-DATA-STORE]
- [ ] Declare the models in `daw.td` and generate their Osprey types [STUDIO-PLUGIN-DATA-STORE]
- [ ] Save the name and each parameter's unit, which the worker already sends. Older songs still open and save without loss [DAW-PROJECT-ROUNDTRIP]
- [ ] A bounded JSON5 reader for `moduleinfo.json`: maker, version, sub-categories and `Compatibility`. The [module browser](studio.md#module-browser-studio-module-browser) needs the same reader for makers, so build it once [STUDIO-PLUGIN-DATA-SAFETY] [STUDIO-MODULE-BROWSER-VST]

## 2. Repoint and remap, without a window

- [ ] `PluginRemap` as one checked edit in `daw::ProjectEdits`: values, modulation inputs, cable input numbers, routes and control targets, all or nothing [STUDIO-PLUGIN-DATA-REMAP]
- [ ] Controls keep their old name and place, so envelopes, OSC and AI notes still find them. Journey: a clip shared by two tracks, only one of them remapped, and a new plug-in that has its own "Volume" [STUDIO-PLUGIN-DATA-REMAP-NAMES]
- [ ] Unmatched parameters stay in the song and can be matched later [STUDIO-PLUGIN-DATA-KEEP]
- [ ] Value rules: same position and by hand, with knob ranges converted [STUDIO-PLUGIN-DATA-REMAP-VALUES]
- [ ] Refusals: two onto one, an unknown ID, a bad class ID, cables that no longer fit, too many parameters [STUDIO-PLUGIN-DATA-REPOINT] [STUDIO-PLUGIN-DATA-SAFETY]
- [ ] Check the candidate sources, then prove the four properties on the shipped code and run their mutants [STUDIO-PLUGIN-DATA-PROOFS]

## 3. The window

- [ ] Draw it with a 5-parameter effect and a 400-parameter synth, and agree the design before building [STUDIO-PLUGIN-DATA-WINDOW]
- [ ] Open it from the module's menu, the Edit menu, a shortcut, the palette and a missing plug-in's card [STUDIO-PLUGIN-DATA-OPEN]
- [ ] Plug-in part: edit each field, and choose a replacement from the installed plug-ins, likely ones first [STUDIO-PLUGIN-DATA-REPOINT]
- [ ] Parameter part: edit, match and filter, with undecided rows first and what uses each parameter
- [ ] **Guess matches**, with the reason on every row. Check it on pairs with known answers: renamed, renumbered, a reused ID and two equal candidates [STUDIO-PLUGIN-DATA-GUESS]
- [ ] **Apply to all** modules in the song that use the plug-in [STUDIO-PLUGIN-DATA-REPOINT]
- [ ] Keyboard, screen reader and goldens [DAW-ACCESS]
- [ ] Journey: open a song whose synth is missing, repoint it, match "Volume" to "Gain", apply, hear its envelope move the new control, undo to the exact old text, redo, save and reopen

## 4. Ask the AI

- [ ] The prompt box can aim at one plug-in [PROMPT-TARGET] [STUDIO-PLUGIN-DATA-AI]
- [ ] The six tools, through the same checked edit [PROMPT-TOOLS]
- [ ] Unsure matches are left for the user, on their rows, with the agent's reason
- [ ] Journey with the scripted agent: "Move this to SomeSynth4 and fix the parameters", a wrong guess refused, one undo for the whole prompt, and a parameter named like an instruction treated as data [PROMPT-AGENT-SCRIPTED]
- [ ] Try it with a real agent on a real pair of plug-in versions, and write down how many matches were right

## 5. When Studio hosts VST3 itself

Waits for the [in-process host](studio.md#graph-and-hosted-playback-acceptance-studio-routing-verify-synth-render-blocks) [SYNTH-HOST-VST-INPROCESS].

- [ ] Save steps and readings, then add the **same reading** rule, with the largest difference shown [STUDIO-PLUGIN-DATA-REMAP-VALUES]
- [ ] Ask the plug-in: `IRemapParamID` and `IPluginCompatibility` [STUDIO-PLUGIN-DATA-GUESS]
- [ ] Load the new plug-in and check it before Apply [STUDIO-PLUGIN-DATA-KEEP]
- [ ] Save a plug-in's private data with the song, then keep it or offer it to a declared replacement [STUDIO-PLUGIN-DATA-STATE]
- [ ] Journey with two test plug-ins built as versions 3 and 4 of one synth: a new class ID, a renamed, a renumbered, a removed and a rescaled parameter
