NORDLYS FOR MAC (test version, December 2026)

Nordlys Sampler, Nordlys Klang (reverb), Nordlys Ekko (echo) and Nordlys Faser (phaser).
VST3 for macOS 10.15 or newer, Intel and Apple Silicon. For Cubase, Ableton Live, Reaper, Studio One and other VST3 hosts.
Logic Pro and GarageBand cannot use VST3 plugins.

This is the first Mac version. It has been tested automatically on an Intel Mac, not yet by hand in a music program
and not yet on Apple Silicon. Please tell me how it works: https://github.com/kwillu/kwillu.github.io/issues/1

INSTALL
1. Close your music program.
2. In Finder, choose Go > Go to Folder, paste this and press Return:
      ~/Library/Audio/Plug-Ins/VST3
   If the folder does not exist, use ~/Library/Audio/Plug-Ins and make a folder called VST3 there.
3. Drag the four .vst3 files into that folder.
4. These free plugins are not registered with Apple, so macOS blocks them until you allow them.
   Open Terminal, paste this line and press Return:
      xattr -dr com.apple.quarantine ~/Library/Audio/Plug-Ins/VST3/Nordlys*
5. Start your music program and scan for new plugins.

SOUNDS FOR NORDLYS SAMPLER
The factory sounds need a separate download (478 MB): https://kwillu.github.io
Unzip it into your Music folder, then press ADD FOLDER in Nordlys Sampler and choose the unzipped folder.
You can also use the sampler with your own WAV files, without that download.
On a Mac, the sampler records from a track through Side-Chain, not straight from the sound card.

Your sounds are saved in Music > Nordlys Sampler and Music > Nordlys Klang.

Source code and licence (GPLv3): https://github.com/kwillu/kwillu.github.io
