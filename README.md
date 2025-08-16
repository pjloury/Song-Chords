# Song Chords - Advanced MIDI Piano Learning App

A comprehensive macOS application that transforms your MIDI keyboard into a powerful piano learning tool with real-time chord detection, progression practice, and AI-powered song search.

## 🎹 **Core Features**

### **MIDI & Audio**
- **Automatic MIDI Detection**: Auto-connects to MIDI devices on launch
- **High-Quality Piano Sounds**: Real AIFF piano samples + synthetic fallback
- **Polyphonic Playback**: Play multiple notes simultaneously
- **Velocity Sensitivity**: Volume responds to how hard you press keys
- **Real-time Audio**: Low-latency playback using AVAudioEngine

### **Chord Recognition**
- **Advanced Chord Detection**: Identifies 50+ chord types (triads, 7ths, 9ths, 11ths, 13ths)
- **Inversion Handling**: Recognizes chords regardless of note order
- **Real-time Analysis**: Shows chord names and types as you play
- **Smart Root Detection**: Uses music theory to determine primary chord names

### **Practice Modes**
- **Random Chord Progressions**: 20+ common pop song progressions
- **Progression Practice**: Visual feedback with green/yellow highlighting
- **Progress Tracking**: Shows which chords you've successfully played
- **Roman Numeral Notation**: I-IV-V-vi format for music theory learning

### **AI-Powered Learning**
- **OpenAI Song Search**: Find chords for any song using AI
- **Random Song Selection**: 40+ popular songs automatically selected
- **Structured Results**: Clean JSON parsing for reliable chord data
- **Fast Response**: Optimized for quick song lookups

### **User Experience**
- **Side Menu Settings**: Clean main UI with collapsible settings
- **Responsive Design**: Maintains consistent heights, no UI flickering
- **Modern SwiftUI**: Native macOS interface with smooth animations
- **Auto-save**: Remembers your OpenAI API key and preferences

## 🚀 **Getting Started**

### **Requirements**
- macOS 15.0 or later
- MIDI keyboard or controller
- OpenAI API key (for song search feature)

### **Installation**
1. Clone or download this repository
2. Open `Song Chords.xcodeproj` in Xcode
3. Build and run the project (⌘+R)
4. Connect your MIDI keyboard

### **First Launch Setup**
1. **MIDI Connection**: App auto-connects to your keyboard
2. **OpenAI Key**: Click the hamburger menu (☰) → "OpenAI Key"
3. **Enter your API key**: Get one from [OpenAI's website](https://platform.openai.com/)
4. **Start Playing**: Press keys to hear piano sounds and see chord detection

## 🎯 **How to Use**

### **Basic Piano Playing**
- **Connect MIDI**: Automatically detects and connects to your keyboard
- **Play Notes**: Press keys to hear realistic piano sounds
- **View Chords**: See active notes and detected chord names in real-time
- **Velocity Control**: Harder key presses = louder volume

### **Chord Progression Practice**
1. **Choose Mode**: Click "Random Progression" or "Random Song"
2. **Practice Chords**: Play the highlighted chord to advance
3. **Visual Feedback**: 
   - 🟢 **Green background**: Chord successfully played
   - 🟡 **Yellow border**: Currently playing chord
4. **Progress Tracking**: Watch as you complete each progression

### **Song Search with AI**
1. **Enter Song Name**: Type any song title in the search bar
2. **Press Enter**: Automatically searches using OpenAI
3. **View Results**: See chord progression with note names
4. **Practice**: Use the results for your own practice session

### **Sample Management**
- **Real Piano Samples**: High-quality AIFF files from your `NoteFiles/` folder
- **Synthetic Fallback**: Generated piano sounds if samples aren't available
- **Format Support**: WAV, AIFF, MP3, M4A, FLAC
- **Naming Convention**: `Piano.{velocity}.{note}.{octave}.aiff`

## 🔧 **Technical Architecture**

### **Core Components**
- **MIDIManager**: Handles MIDI communication, audio synthesis, and chord analysis
- **ContentView**: SwiftUI interface with side menu and practice modes
- **Audio Engine**: AVAudioEngine with polyphonic playback and sample management
- **Chord Detection**: Music theory-based algorithm for 50+ chord types

### **Audio System**
- **Sample Library**: Dictionary mapping MIDI notes to audio buffers
- **Real Samples**: AIFF files loaded from app bundle
- **Synthetic Generation**: Mathematical synthesis with harmonics and envelopes
- **Format Conversion**: Automatic conversion to target audio format
- **Performance**: 5-second sample limit for optimal memory usage

### **MIDI Implementation**
- **Auto-connection**: Connects to first available device on launch
- **Real-time Events**: Handles Note On/Off with velocity sensitivity
- **Device Management**: Refresh and reconnect functionality
- **Error Handling**: Graceful fallbacks for connection issues

### **AI Integration**
- **OpenAI API**: GPT-3.5-turbo for song chord retrieval
- **Structured Prompts**: JSON-formatted responses for reliability
- **Error Handling**: Network error detection and user feedback
- **API Key Management**: Secure storage in UserDefaults

## 📁 **Project Structure**
```
Song Chords/
├── Song_ChordsApp.swift          # App entry point
├── ContentView.swift             # Main UI with practice modes
├── MIDIManager.swift             # Core MIDI, audio, and chord logic
├── Song_Chords.entitlements      # MIDI, audio, and network permissions
├── NoteFiles/                    # Your piano AIFF samples
├── Assets.xcassets/              # App icons and visual assets
└── README.md                     # This documentation
```

## 🎵 **Chord Detection Capabilities**

### **Triads**
- **Major**: C, G, F, D, A, E, B
- **Minor**: Am, Em, Dm, Bm, F#m, C#m, G#m
- **Diminished**: Cdim, Ddim, Edim, F#dim
- **Augmented**: Caug, Gaug, Faug

### **Extended Chords**
- **7ths**: Cmaj7, Dm7, G7, Fmaj7, Am7, Em7
- **9ths**: Cmaj9, Dm9, G9, Fmaj9
- **11ths**: Cmaj11, Dm11, G11
- **13ths**: Cmaj13, Dm13, G13

### **Inversions & Analysis**
- **Root Position**: Standard chord voicings
- **Inversions**: Recognizes chord variations
- **Alternative Names**: Shows multiple interpretations
- **Music Theory**: Proper root note detection

## 🚨 **Troubleshooting**

### **No Sound from MIDI Keyboard**
- Check MIDI connection status in side menu
- Verify audio permissions in System Preferences
- Ensure samples are loaded (check audio status)
- Try switching between real/synthetic samples

### **MIDI Connection Issues**
- Refresh MIDI devices in side menu
- Check USB/Bluetooth connection
- Restart the app after connecting keyboard
- Verify device appears in Audio MIDI Setup

### **OpenAI Search Not Working**
- Verify API key is set in side menu
- Check internet connection
- Ensure API key has sufficient credits
- Check console for error messages

### **Performance Issues**
- Switch to synthetic samples if real samples are slow
- Reduce sample duration in code (currently 5 seconds)
- Check available system memory
- Close other audio applications

## 🔒 **Permissions & Security**

### **Required Entitlements**
- `com.apple.security.device.midi`: MIDI device access
- `com.apple.security.device.audio-input`: Audio input
- `com.apple.security.device.audio-output`: Audio output
- `com.apple.security.network.client`: OpenAI API calls
- `com.apple.security.network.server`: Network services

### **Data Privacy**
- **OpenAI API Key**: Stored locally in UserDefaults
- **No Data Collection**: App doesn't send personal data
- **Local Processing**: All MIDI and audio processing is local
- **Network**: Only for OpenAI song search requests

## 🎓 **Learning Resources**

### **Chord Progressions Included**
- **Pop**: I-V-vi-IV, vi-IV-I-V, I-IV-V-vi
- **Rock**: I-IV-V, I-V-vi-iii, IV-V-vi-iii
- **Jazz**: ii-V-I, I-vi-ii-V
- **Country**: I-V-ii-IV
- **Blues**: I-IV-V

### **Music Theory Features**
- **Roman Numeral Notation**: Standard music theory format
- **Chord Relationships**: Understanding key centers
- **Progression Practice**: Common song patterns
- **Real-time Feedback**: Immediate chord recognition

## 🚀 **Future Enhancements**

### **Planned Features**
- **Recording**: Save and playback practice sessions
- **Metronome**: Tempo control for practice
- **Sheet Music**: Display notation for detected chords
- **Custom Progressions**: User-defined practice patterns
- **Statistics**: Track practice time and progress

### **Audio Improvements**
- **More Sample Libraries**: Additional piano sounds
- **Effects**: Reverb, chorus, and other audio effects
- **Multi-timbral**: Different instruments for different octaves
- **Sample Editing**: Trim and adjust individual samples

## 📄 **License**

This project is open source and available under the MIT License.

## 🤝 **Contributing**

Contributions are welcome! Areas for improvement:
- Additional chord detection algorithms
- More sample library support
- UI/UX enhancements
- Performance optimizations
- Bug fixes and testing

## 💬 **Support**

For issues or questions:
1. Check the troubleshooting section above
2. Review console output for error messages
3. Open an issue in the project repository
4. Include your macOS version and MIDI device model

---

**Built with ❤️ using SwiftUI, CoreMIDI, and AVFoundation**

*Transform your MIDI keyboard into a comprehensive piano learning tool with AI-powered assistance and real-time chord recognition.*
