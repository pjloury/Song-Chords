## 🎵 **Song Chords - Advanced MIDI Piano Learning App**

A comprehensive macOS application that transforms your MIDI keyboard into an intelligent piano learning tool. Features real-time chord detection, AI-powered song search, chord progression practice, and now **favorites management** for quick access to your most-used progressions.

### ✨ **Key Features**

#### **🎹 MIDI & Audio**
- **Real-time MIDI Detection**: Connect any MIDI keyboard and get instant feedback
- **High-Quality Audio**: Choose between synthetic tones or realistic piano samples
- **Custom Sample Support**: Load your own AIFF/WAV piano samples with automatic note detection
- **Polyphonic Playback**: Play multiple notes simultaneously with proper chord recognition
- **Real-time Responsiveness**: Optimized audio engine prevents sound stacking and ensures immediate playback like a real piano
- **Rapid Note Handling**: Advanced audio node management prevents delays when rapidly spamming keys
- **Audio Quality**: Smooth volume transitions and proper note state tracking eliminate static pops and overlapping notes
- **Immediate Note Stopping**: Notes stop playing instantly when keys are released, regardless of how rapidly they were tapped
- **Aggressive Cleanup**: Force stops all audio players when no keys are pressed to prevent lingering sounds

#### **🎯 Smart Chord Detection**
- **Advanced Chord Recognition**: Identifies triads, 7ths, 9ths, 11ths, 13ths, and inversions
- **Real-time Analysis**: Instantly detects chords as you play them
- **Inversion Handling**: Recognizes chord inversions (e.g., A-C-E and C-E-A both as A minor)
- **Smart Root Detection**: Automatically determines the most logical root note for complex voicings

#### **🎼 Chord Progression Practice**
- **20 Common Progressions**: Pre-loaded with popular pop, rock, jazz, and blues progressions
- **Random Selection**: Practice with different progressions each time
- **Visual Feedback**: Darker green background highlighting for completed chords, green background with golden border for currently playing
- **Dual Notation**: Both letter format (C, G, Am, F) and numerical notation (I, V, vi, IV) always displayed
- **Unified UI**: Both progression and performance modes show chord names, letter format, and numerical notation
- **Performance Voicings**: Left-hand voicing suggestions and performance notes for advanced playing
- **Melody Notes**: AI-generated melody suggestions displayed alongside chord progressions
- **Improved Layout**: Proper spacing and container sizing to prevent clipping and ensure all elements are visible
- **Clear Mode Selection**: Visual feedback shows which view mode (progression vs performance) is currently active

#### **🤖 AI-Powered Song Search**
- **OpenAI Integration**: Search for any song and get accurate chord progressions
- **Performance Voicings**: Get left-hand voicing suggestions for authentic piano playing
- **Melody Notes**: Display main melody notes alongside chord progressions
- **Random Song Selection**: Let AI pick popular songs for practice

#### **⭐ NEW: Favorites Management**
- **Star Toggle**: Click the ⭐ icon next to any chord progression name to add/remove from favorites
- **Progression-Based**: Favorites are uniquely saved based on chord progression notation (e.g., "I-V-vi-IV"), not song names
- **Song Names**: Each favorite shows which pop songs use that progression in parentheses
- **Persistent Storage**: Favorites are automatically saved and restored between app sessions
- **Quick Access**: View all favorites in the settings side menu
- **Smart Organization**: Each favorite shows both letter notation (C - G - Am) and Roman numeral notation (I - V - vi)
- **One-Click Practice**: Click any favorite to instantly load it for practice

#### **🎛️ Performance Modes**
- **Progression View**: Traditional chord progression display with Roman numerals
- **Performance View**: Left-hand voicing suggestions and performance notes
- **Mode Switching**: Toggle between views with dedicated buttons
- **Responsive Layout**: Adapts to window size with automatic wrapping

#### **🔧 Advanced Settings**
- **MIDI Device Management**: Auto-connect, manual connection, and device status monitoring
- **Audio Configuration**: Sample mode selection and audio engine status
- **API Key Management**: Secure OpenAI API key storage and management
- **Side Menu Access**: Hamburger menu for quick settings access

### 🚀 **Getting Started**

1. **Launch the App**: Open Song Chords and grant necessary permissions
2. **Connect MIDI**: Your keyboard should auto-connect, or use the settings menu
3. **Choose Practice Mode**: 
   - Select a random progression
   - Search for a specific song
   - Use your favorites for quick access
4. **Start Playing**: Press keys to see real-time chord detection
5. **Practice Progressions**: Work through chord sequences with visual feedback
6. **Build Your Favorites**: Star ⭐ your favorite progressions for quick access

### 💾 **Favorites System**

The new favorites system makes it easy to build a personal library of chord progressions:

- **Adding Favorites**: Click the ⭐ icon next to any progression name (empty star = not favorited, filled star = favorited)
- **Progression-Based**: Favorites are uniquely identified by their chord progression notation (e.g., "I-V-vi-IV"), allowing multiple songs with the same progression to share one favorite entry
- **Viewing Favorites**: Open the side menu (☰) and scroll to the "Favorites" section
- **Quick Selection**: Click any favorite to instantly load it for practice
- **Smart Organization**: Each favorite shows the progression notation as the title, with chord letters and numbers as subtitles
- **Automatic Persistence**: Favorites are saved automatically and restored when you relaunch the app

### 🎵 **Sample Support**

The app supports multiple audio sample formats:
- **Built-in Synthesis**: Clean, responsive sine wave tones
- **Custom AIFF/WAV**: Load your own high-quality piano samples
- **Automatic Detection**: Samples are automatically mapped to correct notes
- **Performance Optimized**: 5-second sample loading for fast response

### 🔑 **OpenAI Integration**

- **Song Search**: Find chord progressions for any song
- **Performance Guidance**: Get left-hand voicing suggestions
- **Melody Information**: Display main melody notes
- **Secure Storage**: API keys are stored securely in UserDefaults

### 🛠️ **Technical Requirements**

- **macOS 15.0+**: Modern macOS with SwiftUI support
- **MIDI Keyboard**: Any USB or Bluetooth MIDI device
- **Audio Output**: Built-in speakers or external audio interface
- **Internet Connection**: Required for OpenAI song search
- **Permissions**: MIDI, audio input/output, and network access

### 📱 **User Interface**

- **Modern SwiftUI**: Clean, responsive interface that adapts to window size
- **Side Menu**: Accessible via hamburger button (☰) for settings and favorites
- **Responsive Layout**: Automatically adjusts to different window sizes
- **Visual Feedback**: Color-coded chord highlighting and status indicators
- **Intuitive Controls**: Clear buttons and organized sections

### 🎯 **Perfect For**

- **Piano Students**: Learn chord progressions with visual feedback
- **Songwriters**: Practice common progressions and explore new ones
- **Musicians**: Develop muscle memory for chord shapes and transitions
- **Teachers**: Demonstrate chord theory and progressions
- **Hobbyists**: Enjoy playing piano with intelligent accompaniment

### 🔄 **Recent Updates**

- **Favorites System**: Star and organize your favorite progressions
- **Performance Voicings**: Get authentic left-hand suggestions
- **Melody Notes**: Display main melody alongside chords
- **Improved Layout**: Side-by-side chord progression and melody display
- **Enhanced Persistence**: Automatic saving of favorites and preferences

---

**Song Chords** transforms your MIDI keyboard into an intelligent piano learning companion, combining real-time chord detection, AI-powered song search, and now a powerful favorites system for personalized practice sessions. Whether you're learning your first chord progression or mastering complex jazz voicings, Song Chords provides the tools and feedback you need to excel.
