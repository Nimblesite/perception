# Filming Studio

## The recorder [STUDIO-RECORD]

`make record` films the Perception Studio that is on screen while it plays its marked section, without restarting it or bringing it to the front. The [recorder](../../../src/studio/record/main.ospml) is an Osprey program for macOS 15 or newer, and it needs ffmpeg.

- **What is filmed.** Every window Studio has open, patch windows included, on any display and behind any other window. Each window is its own recording, which follows the window when it or a display moves. The windows are then put under one another, the highest on screen first and all equally wide, never side by side: a wide film can't be posted.
- **Ready to post.** The film fits what X takes: H.264 and AAC, at most 1920 by 1200 lying or 1200 by 1900 standing, no wider than 16:9 and no narrower than 9:16. Black bars fill the rest.
- **From where to where.** It presses Play, so the song runs from the start marker to the end marker ([DAW-TRANSPORT-RANGE](studio.md)). A song already playing is stopped first. The film starts on the first sound and ends with the song. With Loop on it ends at Stop.
- **Where it goes.** `~/Movies/Perception`, or the file named by `OUT`. Never the repository, which is public.
- **Permissions.** The terminal it runs in needs Screen Recording and Accessibility, under Privacy & Security.

### The sound [STUDIO-RECORD-SOUND]

The sound is Master, made again by Studio's own renderer from the song as it was when Play was pressed. A captured sound can lose whole seconds on a busy Mac while Studio plays on. The captured sound places Master against the picture, and it is used itself, with a message, only when Master can't be made. A dial moved during the take is seen but not heard. The microphone is never recorded.

## The macOS package [MACOS]

`@osprey/macos` ([src/macos](../../../src/macos)) reaches any macOS framework from Osprey over the C ABI, with no C, Objective-C or Swift of its own. It will move to the Osprey repository.

- **C functions [MACOS-C].** Any function of any framework, by name, through the system's libffi.
- **Objective-C [MACOS-OBJC].** Classes, messages, text and arrays, through the C functions of Apple's Objective-C runtime.
- **Calls back [MACOS-HANDLER].** Completion handlers and delegates. macOS calls them on a thread of its own, and the program waits for each with a time limit.
- **Controls [MACOS-ACCESSIBILITY].** A running application's controls, found by name and pressed.
- **Windows [MACOS-SCREEN].** ScreenCaptureKit: the windows on screen, a recording of one, and the sound of one application.
