import Foundation
import CoreMIDI
import AVFoundation
import Combine

// MARK: - Data Structures

struct Chord: Identifiable, Codable, Hashable {
    let id = UUID()
    let name: String
    let notes: [String]
    let midiNotes: [Int]
    let leftHandVoicing: [String]? // New: specific left-hand notes to play
    let voicingDescription: String? // New: description of the voicing
}

struct ChordProgression: Codable {
    let name: String
    let chords: [Chord]
    let chordProgressionNotation: String
    let isPerformanceVoicing: Bool // New: distinguishes progression vs performance
    let performanceNotes: String? // New: additional performance guidance
    let melodyNotes: [String]? // New: melody notes for the song
}

class MIDIManager: NSObject, ObservableObject {
    @Published var availableDevices: [MIDIDevice] = []
    @Published var connectedDevices: [MIDIDevice] = []
    @Published var isConnected = false
    @Published var activeNotes: [String] = []
    @Published var audioStatus: String = "Initializing..."
    @Published var useRealPianoSamples = true
    @Published var sampleMode: String = "Real Piano Samples"
    @Published var currentChord: String = ""
    @Published var chordType: String = ""
    @Published var currentProgression: ChordProgression?
    @Published var progressionProgress: Int = 0
    @Published var showProgressionMode = false
    @Published var successfullyPlayedChords: Set<Int> = [] // Track which chords were played successfully
    @Published var currentlyPlayingChordIndex: Int? = nil // Track which chord is currently being played
    @Published var showPerformanceVoicings = false // Track whether to show progression or performance voicings
    @Published var searchQuery: String = ""
    @Published var isSearching: Bool = false
    @Published var searchResults: [ChordProgression] = []
    @Published var searchError: String = ""
    
    private var midiClient: MIDIClientRef = 0
    private var inputPort: MIDIPortRef = 0
    private var audioEngine: AVAudioEngine
    private var audioPlayerNode: AVAudioPlayerNode
    private var audioFormat: AVAudioFormat
    private var sampleLibrary: [UInt8: AVAudioPCMBuffer] = [:]
    private var activeNotePlayers: [UInt8: AVAudioPlayerNode] = [:]
    var isAudioReady = false
    
    // OpenAI API configuration
    private let openAIBaseURL = "https://api.openai.com/v1/chat/completions"
    private var openAIAPIKey: String = ""
    
    // Use faster model for better response times - gpt-3.5-turbo is a proper chat model
    private let openAIModel = "gpt-3.5-turbo"
    
    // Chord progression data
    private let commonProgressions: [ChordProgression] = [
        ChordProgression(name: "I-V-vi-IV (Pop Punk)", chords: [
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "I-V-vi-IV", isPerformanceVoicing: true, performanceNotes: "Classic pop left-hand pattern: root + 5th for each chord", melodyNotes: ["C", "D", "E", "F", "G", "A", "B", "C"]),
        
        ChordProgression(name: "vi-IV-I-V (Pop Ballad)", chords: [
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "vi-IV-I-V", isPerformanceVoicing: true, performanceNotes: "Ballad style: gentle root + 5th pattern", melodyNotes: ["A", "B", "C", "D", "E", "F", "G", "A"]),
        
        ChordProgression(name: "I-IV-V (Blues)", chords: [
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "I-IV-V", isPerformanceVoicing: true, performanceNotes: "Blues style: strong root + 5th with swing feel", melodyNotes: ["C", "D", "E", "F", "G", "A", "B", "C"]),
        
        ChordProgression(name: "ii-V-I (Jazz)", chords: [
            Chord(name: "Dm", notes: ["D", "F", "A"], midiNotes: [62, 65, 69], leftHandVoicing: ["D", "A"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "ii-V-I", isPerformanceVoicing: true, performanceNotes: "Jazz style: root + 5th with optional 7th extensions", melodyNotes: ["D", "E", "F", "G", "A", "B", "C", "D"]),
        
        ChordProgression(name: "I-vi-IV-V (50s)", chords: [
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "I-vi-IV-V", isPerformanceVoicing: true, performanceNotes: "50s style: steady root + 5th pattern", melodyNotes: ["C", "D", "E", "F", "G", "A", "B", "C"]),
        
        ChordProgression(name: "I-V-vi-iii (Rock)", chords: [
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Em", notes: ["E", "G", "B"], midiNotes: [64, 67, 71], leftHandVoicing: ["E", "B"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "I-V-vi-iii", isPerformanceVoicing: true, performanceNotes: "Rock style: driving root + 5th pattern", melodyNotes: ["C", "D", "E", "F", "G", "A", "B", "C"]),
        
        ChordProgression(name: "vi-V-IV-III (Minor Pop)", chords: [
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "E", notes: ["E", "G#", "B"], midiNotes: [64, 68, 71], leftHandVoicing: ["E", "B"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "vi-V-IV-III", isPerformanceVoicing: true, performanceNotes: "Minor pop: moody root + 5th pattern", melodyNotes: ["A", "B", "C", "D", "E", "F", "G", "A"]),
        
        ChordProgression(name: "I-IV-vi-V (Alternative)", chords: [
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "I-IV-vi-V", isPerformanceVoicing: true, performanceNotes: "Alternative style: varied root + 5th pattern", melodyNotes: ["C", "D", "E", "F", "G", "A", "B", "C"]),
        
        ChordProgression(name: "ii-vi-V-I (Jazz Standard)", chords: [
            Chord(name: "Dm", notes: ["D", "F", "A"], midiNotes: [62, 65, 69], leftHandVoicing: ["D", "A"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "ii-vi-V-I", isPerformanceVoicing: true, performanceNotes: "Jazz standard: sophisticated root + 5th with extensions", melodyNotes: ["D", "E", "F", "G", "A", "B", "C", "D"]),
        
        ChordProgression(name: "I-V-ii-IV (Country)", chords: [
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Dm", notes: ["D", "F", "A"], midiNotes: [62, 65, 69], leftHandVoicing: ["D", "A"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "I-V-ii-IV", isPerformanceVoicing: true, performanceNotes: "Country style: steady root + 5th with twang", melodyNotes: ["C", "D", "E", "F", "G", "A", "B", "C"]),
        
        ChordProgression(name: "vi-iii-IV-I (Pop Minor)", chords: [
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Em", notes: ["E", "G", "B"], midiNotes: [64, 67, 71], leftHandVoicing: ["E", "B"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "vi-iii-IV-I", isPerformanceVoicing: true, performanceNotes: "Pop minor: emotional root + 5th pattern", melodyNotes: ["A", "B", "C", "D", "E", "F", "G", "A"]),
        
        ChordProgression(name: "I-vi-ii-V (Jazz Pop)", chords: [
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Dm", notes: ["D", "F", "A"], midiNotes: [62, 65, 69], leftHandVoicing: ["D", "A"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "I-vi-ii-V", isPerformanceVoicing: true, performanceNotes: "Jazz pop: smooth root + 5th with jazz feel", melodyNotes: ["C", "D", "E", "F", "G", "A", "B", "C"]),
        
        ChordProgression(name: "IV-V-vi-iii (Pop Rock)", chords: [
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Em", notes: ["E", "G", "B"], midiNotes: [64, 67, 71], leftHandVoicing: ["E", "B"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "IV-V-vi-iii", isPerformanceVoicing: true, performanceNotes: "Pop rock: energetic root + 5th pattern", melodyNotes: ["F", "G", "A", "B", "C", "D", "E", "F"]),
        
        ChordProgression(name: "I-IV-V-vi (Pop Major)", chords: [
            Chord(name: "C", notes: ["C", "E", "G"], midiNotes: [60, 64, 67], leftHandVoicing: ["C", "G"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "F", notes: ["F", "A", "C"], midiNotes: [65, 69, 72], leftHandVoicing: ["F", "C"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "G", notes: ["G", "B", "D"], midiNotes: [67, 71, 74], leftHandVoicing: ["G", "D"], voicingDescription: "Root + 5th in left hand"),
            Chord(name: "Am", notes: ["A", "C", "E"], midiNotes: [69, 72, 76], leftHandVoicing: ["A", "E"], voicingDescription: "Root + 5th in left hand")
        ], chordProgressionNotation: "I-IV-V-vi", isPerformanceVoicing: true, performanceNotes: "Pop major: bright root + 5th pattern", melodyNotes: ["C", "D", "E", "F", "G", "A", "B", "C"])
    ]
    
    // Favorites management
    @Published var favoriteProgressions: [ChordProgression] = []
    @Published var favoriteSongNames: [String: [String]] = [:] // Track song names for each progression notation
    
    // Audio cleanup and performance
    private var lastCleanupTime: Date = Date()
    private let cleanupInterval: TimeInterval = 5.0 // Clean up every 5 seconds
    
    // Note state tracking to prevent overlapping notes
    private var noteStates: [UInt8: Bool] = [:] // Track if a note is currently pressed
    private var noteStartTimes: [UInt8: Date] = [:] // Track when each note started
    
    override init() {
        // Initialize audio engine and format
        audioEngine = AVAudioEngine()
        audioPlayerNode = AVAudioPlayerNode()
        audioFormat = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        
        super.init()
        
        // Load stored OpenAI API key
        openAIAPIKey = getStoredAPIKey()
        
        // Setup MIDI
        setupMIDI()
        
        // Setup audio
        setupAudioEngine()
        
        // Load samples
        loadPianoSamples()
        
        // Auto-connect to MIDI devices on launch (after initialization is complete)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.refreshMIDIDevices()
        }
        
        // Load favorites
        loadFavorites()
    }
    
    private func setupAudioEngine() {
        // Don't create a new audio engine - use the existing one from init()
        
        // Create a player node for audio output
        audioEngine.attach(audioPlayerNode)
        
        // Connect the player node to the main mixer (output)
        audioEngine.connect(audioPlayerNode, to: audioEngine.mainMixerNode, format: audioFormat)
        
        // Prepare the audio engine
        audioEngine.prepare()
        
        do {
            try audioEngine.start()
            print("Audio engine started successfully")
        } catch {
            print("Failed to start audio engine: \(error)")
        }
    }
    
    private func setupMIDI() {
        let status = MIDIClientCreate("Song Chords MIDI Client" as CFString, nil, nil, &midiClient)
        guard status == noErr else {
            print("Failed to create MIDI client: \(status)")
            return
        }
        
        let inputStatus = MIDIInputPortCreate(midiClient, "Input Port" as CFString, midiInputCallback, Unmanaged.passUnretained(self).toOpaque(), &inputPort)
        guard inputStatus == noErr else {
            print("Failed to create MIDI input port: \(inputStatus)")
            return
        }
    }
    
    private func startMIDI() {
        refreshMIDIDevices()
    }
    
    func switchToSyntheticSamples() {
        useRealPianoSamples = false
        sampleMode = "Synthetic Samples"
        createPlaceholderSamples()
        isAudioReady = true
        audioStatus = "Synthetic piano samples loaded (\(sampleLibrary.count) notes)"
    }
    
    func showProgressionView() {
        showPerformanceVoicings = false
    }
    
    func showPerformanceView() {
        showPerformanceVoicings = true
    }
    
    func switchToRealPianoSamples() {
        useRealPianoSamples = true
        sampleMode = "Real Piano Samples"
        if loadRealPianoSamples() {
            isAudioReady = true
            audioStatus = "Real piano samples loaded (\(sampleLibrary.count) notes)"
        } else {
            // Fallback to synthetic if real samples fail to load
            createPlaceholderSamples()
            isAudioReady = true
            audioStatus = "Real samples failed, using synthetic (\(sampleLibrary.count) notes)"
        }
    }
    
    private func loadPianoSamples() {
        if useRealPianoSamples {
            if loadRealPianoSamples() {
                isAudioReady = true
                audioStatus = "Real piano samples loaded (\(sampleLibrary.count) notes)"
            } else {
                // Fallback to synthetic samples
                createPlaceholderSamples()
                isAudioReady = true
                audioStatus = "Real samples failed, using synthetic (\(sampleLibrary.count) notes)"
            }
        } else {
            // Use synthetic samples
            createPlaceholderSamples()
            isAudioReady = true
            audioStatus = "Synthetic piano samples loaded (\(sampleLibrary.count) notes)"
        }
    }
    
    private func loadRealPianoSamples() -> Bool {
        // Look for piano samples in the app bundle
        guard let bundlePath = Bundle.main.resourcePath else { return false }
        
        // Check multiple possible sample locations
        let samplePaths = [
            bundlePath + "/NoteFiles/",
            bundlePath + "/Piano Samples/",
            bundlePath + "/LABS Soft Piano/Samples/",
            bundlePath + "/Samples/"
        ]
        
        for samplePath in samplePaths {
            if loadSamplesFromPath(samplePath) {
                return true
            }
        }
        
        // Also check the Documents directory for user-added samples
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let userSamplesPath = documentsPath.appendingPathComponent("Piano Samples").path
            if loadSamplesFromPath(userSamplesPath) {
                return true
            }
        }
        
        return false
    }
    
    private func loadSamplesFromPath(_ path: String) -> Bool {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: path) else { return false }
        
        do {
            let files = try fileManager.contentsOfDirectory(atPath: path)
            var loadedCount = 0
            
            for file in files {
                let filePath = path + file
                let fileURL = URL(fileURLWithPath: filePath)
                
                // Check if it's an audio file
                if isAudioFile(fileURL) {
                    if let note = extractNoteFromFilename(file) {
                        if loadSampleFromFile(note: note, filePath: filePath) {
                            loadedCount += 1
                        }
                    }
                }
            }
            
            return loadedCount > 0
        } catch {
            print("Error reading samples from \(path): \(error)")
            return false
        }
    }
    
    private func isAudioFile(_ url: URL) -> Bool {
        let audioExtensions = ["wav", "aiff", "aif", "mp3", "m4a", "flac"]
        return audioExtensions.contains(url.pathExtension.lowercased())
    }
    
    private func extractNoteFromFilename(_ filename: String) -> UInt8? {
        // Piano One naming pattern: Piano.{velocity}.{note}.aiff
        let pianoOnePattern = "Piano\\.(ff|mf|p|pp)\\.([A-G][#b]?[0-8])\\.aiff"
        
        // Common piano sample naming patterns
        let patterns = [
            // Piano One pattern (highest priority)
            pianoOnePattern,
            // C4, C#4, D4, etc.
            "([A-G]#?)([0-8])",
            // C4.wav, C#4.wav, etc.
            "([A-G]#?)([0-8])\\.[a-zA-Z0-9]+",
            // Note names like "C", "C#", "D"
            "([A-G]#?)",
            // MIDI note numbers like "60", "61", "62"
            "(\\d{2,3})"
        ]
        
        for (index, pattern) in patterns.enumerated() {
            if let regex = try? NSRegularExpression(pattern: pattern, options: []),
               let match = regex.firstMatch(in: filename, options: [], range: NSRange(filename.startIndex..., in: filename)) {
                
                if index == 0 {
                    // Piano One pattern: Piano.ff.C4.aiff
                    let noteRange = Range(match.range(at: 2), in: filename)!
                    let noteName = String(filename[noteRange])
                    return noteNameToMIDI(noteName: noteName, octave: nil)
                } else if pattern.contains("\\d{2,3}") {
                    // MIDI note number
                    let range = Range(match.range(at: 1), in: filename)!
                    let noteStr = String(filename[range])
                    if let note = UInt8(noteStr), note >= 21 && note <= 108 {
                        return note
                    }
                } else if pattern.contains("[0-8]") {
                    // Note name + octave
                    let noteRange = Range(match.range(at: 1), in: filename)!
                    let octaveRange = Range(match.range(at: 2), in: filename)!
                    
                    let noteName = String(filename[noteRange])
                    let octaveStr = String(filename[octaveRange])
                    
                    if let octave = Int(octaveStr) {
                        return noteNameToMIDI(noteName: noteName, octave: octave)
                    }
                } else {
                    // Just note name (assume middle octave)
                    let noteRange = Range(match.range(at: 1), in: filename)!
                    let noteName = String(filename[noteRange])
                    return noteNameToMIDI(noteName: noteName, octave: 4)
                }
            }
        }
        
        return nil
    }
    
    private func noteNameToMIDI(noteName: String, octave: Int?) -> UInt8? {
        let noteNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        
        // Handle flat notes (Bb, Eb, Ab, etc.)
        let flatToSharp: [String: String] = [
            "Bb": "A#", "Eb": "D#", "Ab": "G#", "Db": "C#", "Gb": "F#"
        ]
        
        var processedNoteName = noteName
        if let sharpEquivalent = flatToSharp[noteName] {
            processedNoteName = sharpEquivalent
        }
        
        guard let noteIndex = noteNames.firstIndex(of: processedNoteName) else { return nil }
        
        // If octave is provided, use it; otherwise extract from note name
        var targetOctave: Int
        if let octave = octave {
            targetOctave = octave
        } else {
            // Extract octave from note name like "C4", "B3", etc.
            let octavePattern = "([A-G][#b]?)([0-8])"
            if let regex = try? NSRegularExpression(pattern: octavePattern, options: []),
               let match = regex.firstMatch(in: noteName, options: [], range: NSRange(noteName.startIndex..., in: noteName)) {
                let octaveRange = Range(match.range(at: 2), in: noteName)!
                targetOctave = Int(String(noteName[octaveRange])) ?? 4
            } else {
                targetOctave = 4 // Default to middle octave
            }
        }
        
        let midiNote = UInt8(noteIndex + (targetOctave + 1) * 12)
        return midiNote >= 21 && midiNote <= 108 ? midiNote : nil
    }
    
    private func loadSampleFromFile(note: UInt8, filePath: String) -> Bool {
        let fileURL = URL(fileURLWithPath: filePath)
        
        do {
            let audioFile = try AVAudioFile(forReading: fileURL)
            let audioFormat = audioFile.processingFormat
            
            // Only load the first 5 seconds for better performance
            let maxDuration = 5.0 // 5 seconds
            let maxFrameCount = AVAudioFrameCount(maxDuration * audioFormat.sampleRate)
            let frameCount = min(maxFrameCount, AVAudioFrameCount(audioFile.length))
            
            let audioBuffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: frameCount)!
            
            try audioFile.read(into: audioBuffer)
            audioBuffer.frameLength = frameCount
            
            // Convert to our target format if needed
            if audioFormat != self.audioFormat {
                let convertedBuffer = convertBuffer(audioBuffer, to: self.audioFormat)
                sampleLibrary[note] = convertedBuffer
            } else {
                sampleLibrary[note] = audioBuffer
            }
            
            print("Loaded sample for note \(note) from \(filePath) (first \(Double(frameCount)/audioFormat.sampleRate) seconds)")
            return true
            
        } catch {
            print("Failed to load sample from \(filePath): \(error)")
            return false
        }
    }
    
    private func convertBuffer(_ buffer: AVAudioPCMBuffer, to targetFormat: AVAudioFormat) -> AVAudioPCMBuffer? {
        let converter = AVAudioConverter(from: buffer.format, to: targetFormat)
        guard let converter = converter else { return nil }
        
        let frameCount = AVAudioFrameCount(buffer.frameLength)
        let convertedBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: frameCount)!
        convertedBuffer.frameLength = frameCount
        
        var error: NSError?
        let status = converter.convert(to: convertedBuffer, error: &error) { inNumPackets, outStatus in
            outStatus.pointee = .haveData
            return buffer
        }
        
        if status == .haveData {
            return convertedBuffer
        } else {
            print("Conversion failed: \(error?.localizedDescription ?? "Unknown error")")
            return nil
        }
    }
    
    private func createPlaceholderSamples() {
        // Create high-quality placeholder samples with proper envelope
        let sampleRate = 44100.0
        let duration = 3.0 // 3 seconds of sustained sound
        let frameCount = Int(duration * sampleRate)
        
        for midiNote in 21...108 { // Full piano range (A0 to C8)
            let frequency = pow(2.0, (Double(midiNote) - 69.0) / 12.0) * 440.0
            
            let audioBuffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: AVAudioFrameCount(frameCount))!
            audioBuffer.frameLength = AVAudioFrameCount(frameCount)
            
            guard let leftChannel = audioBuffer.floatChannelData?[0] else { continue }
            
            for frame in 0..<frameCount {
                let time = Double(frame) / sampleRate
                
                // Create a rich harmonic sound (not just sine wave)
                let fundamental = sin(2.0 * .pi * frequency * time)
                let harmonic1 = 0.5 * sin(2.0 * .pi * frequency * 2.0 * time)
                let harmonic2 = 0.25 * sin(2.0 * .pi * frequency * 3.0 * time)
                let harmonic3 = 0.125 * sin(2.0 * .pi * frequency * 4.0 * time)
                
                // Combine harmonics for richer sound
                let combined = fundamental + harmonic1 + harmonic2 + harmonic3
                
                // Apply realistic piano envelope (attack, decay, sustain)
                let envelope = calculatePianoEnvelope(time: time, duration: duration)
                
                // Create mono sample
                let sample = Float(combined * envelope * 0.8)
                leftChannel[frame] = sample
            }
            
            sampleLibrary[UInt8(midiNote)] = audioBuffer
        }
        
        isAudioReady = true
        audioStatus = "Piano samples loaded (\(sampleLibrary.count) notes)"
    }
    
    private func calculatePianoEnvelope(time: Double, duration: Double) -> Double {
        let attack = 0.01    // 10ms attack
        let decay = 0.1      // 100ms decay
        let sustain = 0.7    // 70% sustain level
        
        if time < attack {
            // Attack phase: quick rise
            return time / attack
        } else if time < attack + decay {
            // Decay phase: slight drop to sustain
            let decayTime = time - attack
            let decayProgress = decayTime / decay
            return 1.0 - (decayProgress * (1.0 - sustain))
        } else {
            // Sustain phase: maintain level
            return sustain
        }
    }
    
    func refreshMIDIDevices() {
        // Clear existing devices
        availableDevices.removeAll()
        connectedDevices.removeAll()
        isConnected = false
        
        // Get the number of MIDI sources (input endpoints)
        let sourceCount = MIDIGetNumberOfSources()
        
        for i in 0..<sourceCount {
            let source = MIDIGetSource(i)
            var sourceName: Unmanaged<CFString>?
            let nameStatus = MIDIObjectGetStringProperty(source, kMIDIPropertyName, &sourceName)
            
            if nameStatus == noErr, let name = sourceName?.takeRetainedValue() as String? {
                // Create a MIDI device directly from the source
                let midiDevice = MIDIDevice(id: source, name: name, sourceRef: source)
                availableDevices.append(midiDevice)
                
                // Auto-connect to the first available device
                if availableDevices.count == 1 {
                    connectToDevice(midiDevice)
                }
            }
        }
        
        // If no devices found, show a message
        if availableDevices.isEmpty {
            print("No MIDI devices found")
        }
    }
    
    func connectToDevice(_ device: MIDIDevice) {
        let status = MIDIPortConnectSource(inputPort, device.sourceRef, nil)
        if status == noErr {
            connectedDevices.append(device)
            isConnected = true
            print("Connected to MIDI device: \(device.name)")
        } else {
            print("Failed to connect to MIDI device: \(status)")
        }
    }
    
    func disconnectFromDevice(_ device: MIDIDevice) {
        let status = MIDIPortDisconnectSource(inputPort, device.sourceRef)
        if status == noErr {
            connectedDevices.removeAll { $0.id == device.id }
            isConnected = !connectedDevices.isEmpty
            print("Disconnected from MIDI device: \(device.name)")
        } else {
            print("Failed to disconnect from MIDI device: \(status)")
        }
    }
    
    private func handleMIDIInput(packetList: UnsafePointer<MIDIPacketList>) {
        let packets = packetList.pointee
        var packet = packets.packet
        
        for _ in 0..<packets.numPackets {
            let status = packet.data.0
            let note = packet.data.1
            let velocity = packet.data.2
            
            let command = status & 0xF0
            
            switch command {
            case 0x90: // Note On
                if velocity > 0 {
                    print("Note On: \(note) with velocity \(velocity)")
                    handleNoteOn(note: note, velocity: velocity)
                } else {
                    print("Note Off (velocity 0): \(note)")
                    handleNoteOff(note: note)
                }
            case 0x80: // Note Off
                handleNoteOff(note: note)
            default:
                break
            }
            
            // Move to next packet
            packet = MIDIPacketNext(&packet).pointee
        }
    }
    
    func handleNoteOn(note: UInt8, velocity: UInt8) {
        let noteName = midiNoteToName(note)
        
        // Check if note is already playing to prevent overlapping
        if noteStates[note] == true {
            print("Note \(note) is already playing, ignoring duplicate note-on")
            return
        }
        
        // Mark note as pressed
        noteStates[note] = true
        noteStartTimes[note] = Date()
        
        DispatchQueue.main.async {
            if !self.activeNotes.contains(noteName) {
                self.activeNotes.append(noteName)
            }
            
            // Update chord detection
            self.updateChordDetection()
        }
        
        // Play the note
        startNote(note: note, velocity: velocity)
    }
    
    func handleNoteOff(note: UInt8) {
        let noteName = midiNoteToName(note)
        
        // Check if note was actually pressed
        guard noteStates[note] == true else {
            print("Note \(note) was not pressed, ignoring note-off")
            return
        }
        
        // Mark note as released
        noteStates[note] = false
        noteStartTimes.removeValue(forKey: note)
        
        DispatchQueue.main.async {
            self.activeNotes.removeAll { $0 == noteName }
            
            // Update chord detection
            self.updateChordDetection()
        }
        
        // Stop the note
        stopNote(note: note)
    }
    
    private func midiNoteToName(_ midiNote: UInt8) -> String {
        let noteNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        let octave = Int(midiNote) / 12 - 1
        let noteIndex = Int(midiNote) % 12
        return "\(noteNames[noteIndex])\(octave)"
    }
    
    private func startNote(note: UInt8, velocity: UInt8) {
        print("Starting note \(note) with velocity \(velocity)")
        
        // Immediately stop and clean up any existing note player for this note
        if let existingPlayer = activeNotePlayers[note] {
            // Stop and detach immediately
            existingPlayer.stop()
            audioEngine.detach(existingPlayer)
            activeNotePlayers.removeValue(forKey: note)
            print("Existing note \(note) stopped immediately")
        }
        
        guard let sampleBuffer = sampleLibrary[note] else {
            print("No sample found for note \(note)")
            return
        }
        
        // Create a new player node for this note
        let notePlayer = AVAudioPlayerNode()
        audioEngine.attach(notePlayer)
        audioEngine.connect(notePlayer, to: audioEngine.mainMixerNode, format: audioFormat)
        
        // Apply velocity-based volume with improved scaling for low velocities
        let minVolume: Float = 0.3  // Minimum 30% volume for very low velocities
        let volume = minVolume + (Float(velocity) / 127.0) * (1.0 - minVolume)
        notePlayer.volume = volume
        print("Note \(note) volume set to \(volume) (velocity \(velocity)/127, min volume: \(minVolume))")
        
        // Store the player
        activeNotePlayers[note] = notePlayer
        
        // Schedule the buffer to play once with immediate start and no queuing
        notePlayer.scheduleBuffer(sampleBuffer, at: nil, options: .interrupts, completionHandler: {
            // When buffer completes, clean up the player immediately
            DispatchQueue.main.async {
                // Only clean up if this is still the current player for this note
                if self.activeNotePlayers[note] === notePlayer {
                    // Clean up immediately without delays
                    notePlayer.stop()
                    self.audioEngine.detach(notePlayer)
                    self.activeNotePlayers.removeValue(forKey: note)
                    print("Note \(note) completed and cleaned up immediately")
                }
            }
        })
        
        // Start playing immediately
        notePlayer.play()
    }
    
    private func stopNote(note: UInt8) {
        guard let player = activeNotePlayers[note] else { return }
        
        // Stop the note IMMEDIATELY when key is released
        player.stop()
        audioEngine.detach(player)
        activeNotePlayers.removeValue(forKey: note)
        print("Note \(note) stopped IMMEDIATELY")
        
        // Also ensure the note state is properly cleared
        noteStates[note] = false
        noteStartTimes.removeValue(forKey: note)
    }
    
    private func checkAndCleanupAudioNodes() {
        let now = Date()
        if now.timeIntervalSince(lastCleanupTime) > cleanupInterval {
            cleanupAudioNodes()
            lastCleanupTime = now
        }
    }
    
    private func cleanupAudioNodes() {
        // Immediate cleanup of any orphaned nodes
        let currentPlayers = activeNotePlayers
        for (note, player) in currentPlayers {
            // Force stop and detach any players that might be stuck
            player.stop()
            audioEngine.detach(player)
            activeNotePlayers.removeValue(forKey: note)
        }
        
        print("Audio cleanup completed. Active players: \(activeNotePlayers.count)")
    }
    
    private func updateChordDetection() {
        guard activeNotes.count >= 2 else {
            DispatchQueue.main.async {
                self.currentChord = ""
                self.chordType = ""
                self.currentlyPlayingChordIndex = nil
            }
            
            // If no notes are active, ensure ALL audio players are stopped
            if activeNotes.isEmpty {
                forceStopAllNotes()
            }
            
            return
        }
        
        print("Active notes: \(activeNotes)")
        
        // Convert note names to MIDI note numbers for analysis
        let midiNotes = activeNotes.compactMap { noteName -> Int? in
            let midiNote = noteNameToMIDI(noteName)
            print("Converting \(noteName) to MIDI: \(midiNote ?? -1)")
            return midiNote
        }.sorted()
        
        print("MIDI notes: \(midiNotes)")
        
        guard midiNotes.count >= 2 else { return }
        
        // Analyze the chord
        let (chordName, chordTypeName) = analyzeChord(midiNotes: midiNotes)
        
        print("Chord analysis result: \(chordName) - \(chordTypeName)")
        
        DispatchQueue.main.async {
            self.currentChord = chordName
            self.chordType = chordTypeName
            
            // Always check progression progress for highlighting when there's a current progression
            if self.currentProgression != nil {
                self.checkProgressionProgress()
            }
        }
    }
    
    private func forceStopAllNotes() {
        print("Force stopping all notes - no active notes detected")
        let currentPlayers = activeNotePlayers
        for (note, player) in currentPlayers {
            player.stop()
            audioEngine.detach(player)
            activeNotePlayers.removeValue(forKey: note)
            noteStates[note] = false
            noteStartTimes.removeValue(forKey: note)
        }
        print("All notes force stopped. Active players: \(activeNotePlayers.count)")
    }
    
    private func noteNameToMIDI(_ noteName: String) -> Int? {
        let noteNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        
        // Extract the note and octave (e.g., "C4" -> note: "C", octave: 4)
        let pattern = "([A-G]#?)([0-8])"
        let regex = try? NSRegularExpression(pattern: pattern)
        
        if let match = regex?.firstMatch(in: noteName, range: NSRange(noteName.startIndex..., in: noteName)) {
            let noteRange = Range(match.range(at: 1), in: noteName)!
            let octaveRange = Range(match.range(at: 2), in: noteName)!
            
            let note = String(noteName[noteRange])
            let octave = Int(noteName[octaveRange])!
            
            if let noteIndex = noteNames.firstIndex(of: note) {
                return noteIndex + (octave + 1) * 12
            }
        }
        return nil
    }
    
    private func analyzeChord(midiNotes: [Int]) -> (String, String) {
        guard midiNotes.count >= 2 else { return ("", "") }
        
        // Define note names array
        let noteNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        
        // Normalize all notes to the same octave for analysis
        let normalizedNotes = midiNotes.map { $0 % 12 }.sorted()
        
        print("Normalized notes: \(normalizedNotes)")
        print("Note names for normalized notes: \(normalizedNotes.map { noteNames[$0] })")
        
        // Find the most likely root note using music theory principles
        let primaryChord = findPrimaryChord(normalizedNotes: normalizedNotes, noteNames: noteNames)
        let alternativeInterpretations = findAlternativeInterpretations(normalizedNotes: normalizedNotes, noteNames: noteNames)
        
        print("Primary chord: \(primaryChord.name) - \(primaryChord.type)")
        
        // Create a description that shows both the primary chord and alternatives
        let description = alternativeInterpretations.isEmpty ? 
            primaryChord.type : 
            "\(primaryChord.type) (also: \(alternativeInterpretations.joined(separator: ", ")))"
        
        return (primaryChord.name, description)
    }
    
    private func findPrimaryChord(normalizedNotes: [Int], noteNames: [String]) -> (name: String, type: String) {
        print("🔍 findPrimaryChord called with normalizedNotes: \(normalizedNotes)")
        print("🔍 Note names: \(normalizedNotes.map { noteNames[$0] })")
        
        // For triads, prioritize the most common root positions
        if normalizedNotes.count == 3 {
            print("🔍 Processing 3-note chord...")
            
            // Check for minor triad (most common for A-C-E)
            if normalizedNotes == [0, 3, 7] { // C-Eb-G
                print("🔍 Found Cm (Minor)")
                return ("Cm", "Minor")
            }
            if normalizedNotes == [1, 4, 8] { // C#-E-G#
                print("🔍 Found C#m (Minor)")
                return ("C#m", "Minor")
            }
            if normalizedNotes == [2, 5, 9] { // D-F-A
                print("🔍 Found Dm (Minor)")
                return ("Dm", "Minor")
            }
            if normalizedNotes == [3, 6, 10] { // D#-F#-A#
                print("🔍 Found D#m (Minor)")
                return ("D#m", "Minor")
            }
            if normalizedNotes == [4, 7, 11] { // E-G-B
                print("🔍 Found Em (Minor)")
                return ("Em", "Minor")
            }
            if normalizedNotes == [5, 8, 0] { // F-A-C
                print("🔍 Found F (Major)")
                return ("F", "Major")
            }
            if normalizedNotes == [6, 9, 1] { // F#-A#-C#
                print("🔍 Found F# (Major)")
                return ("F#", "Major")
            }
            if normalizedNotes == [7, 10, 2] { // G-Bb-D (not G-B-D!)
                print("🔍 Found Gm (Minor)")
                return ("Gm", "Minor")
            }
            if normalizedNotes == [8, 11, 3] { // G#-B-D#
                print("🔍 Found G#m (Minor)")
                return ("G#m", "Minor")
            }
            if normalizedNotes == [9, 0, 4] { // A-C-E
                print("🔍 Found Am (Minor)")
                return ("Am", "Minor")
            }
            if normalizedNotes == [10, 1, 5] { // A#-C#-F
                print("🔍 Found A#m (Minor)")
                return ("A#m", "Minor")
            }
            if normalizedNotes == [11, 2, 6] { // B-D-F#
                print("🔍 Found Bm (Minor)")
                return ("Bm", "Minor")
            }
            
            // Check for major triads
            if normalizedNotes == [0, 4, 7] { // C-E-G
                print("🔍 Found C (Major)")
                return ("C", "Major")
            }
            if normalizedNotes == [1, 5, 8] { // C#-F-G#
                print("🔍 Found C# (Major)")
                return ("C#", "Major")
            }
            if normalizedNotes == [2, 6, 9] { // D-F#-A
                print("🔍 Found D (Major)")
                return ("D", "Major")
            }
            if normalizedNotes == [3, 7, 10] { // D#-G-A#
                print("🔍 Found D# (Major)")
                return ("D#", "Major")
            }
            if normalizedNotes == [4, 8, 11] { // E-G#-B
                print("🔍 Found E (Major)")
                return ("E", "Major")
            }
            if normalizedNotes == [5, 9, 0] { // F-A-C
                print("🔍 Found F (Major)")
                return ("F", "Major")
            }
            if normalizedNotes == [6, 10, 1] { // F#-A#-C#
                print("🔍 Found F# (Major)")
                return ("F#", "Major")
            }
            if normalizedNotes == [7, 11, 2] { // G-B-D
                print("🔍 Found G (Major) - SUCCESS!")
                return ("G", "Major")
            }
            if normalizedNotes == [8, 0, 3] { // G#-C-D#
                print("🔍 Found G# (Major)")
                return ("G#", "Major")
            }
            if normalizedNotes == [9, 1, 4] { // A-C#-E
                print("🔍 Found A (Major)")
                return ("A", "Major")
            }
            if normalizedNotes == [10, 2, 5] { // A#-D-F
                print("🔍 Found A# (Major)")
                return ("A#", "Major")
            }
            if normalizedNotes == [11, 3, 6] { // B-D#-F#
                print("🔍 Found B (Major)")
                return ("B", "Major")
            }
            
            print("🔍 No specific triad pattern found, falling back to interval analysis...")
        }
        
        // For other chord types, use the first note as root (fallback)
        let rootNote = noteNames[normalizedNotes[0]]
        let intervals = normalizedNotes.map { ($0 - normalizedNotes[0] + 12) % 12 }
        
        print("🔍 Fallback analysis - rootNote: \(rootNote), intervals: \(intervals)")
        
        // Check for common chord patterns
        if intervals == [0, 4, 7] {
            print("🔍 Fallback found Major chord: \(rootNote)")
            return ("\(rootNote)", "Major")
        }
        if intervals == [0, 3, 7] {
            print("🔍 Fallback found Minor chord: \(rootNote)m")
            return ("\(rootNote)m", "Minor")
        }
        if intervals == [0, 4, 8] {
            print("🔍 Fallback found Augmented chord: \(rootNote)aug")
            return ("\(rootNote)aug", "Augmented")
        }
        if intervals == [0, 3, 6] {
            print("🔍 Fallback found Diminished chord: \(rootNote)dim")
            return ("\(rootNote)dim", "Diminished")
        }
        
        // If no specific pattern, show as cluster
        let noteNamesList = normalizedNotes.map { noteNames[$0] }.joined(separator: "-")
        print("🔍 No pattern found, showing as cluster: \(noteNamesList)")
        return (noteNamesList, "Cluster")
    }
    
    private func findAlternativeInterpretations(normalizedNotes: [Int], noteNames: [String]) -> [String] {
        var alternatives: [String] = []
        
        // For triads, show alternative interpretations
        if normalizedNotes.count == 3 {
            // Check if this could be interpreted as a different chord type
            for (index, note) in normalizedNotes.enumerated() {
                let intervals = normalizedNotes.map { ($0 - note + 12) % 12 }
                
                if intervals == [0, 4, 7] { // Major triad
                    let rootName = noteNames[note]
                    alternatives.append("\(rootName) (root)")
                }
                if intervals == [0, 3, 7] { // Minor triad
                    let rootName = noteNames[note]
                    alternatives.append("\(rootName)m (root)")
                }
                if intervals == [0, 4, 9] { // Major 6th
                    let rootName = noteNames[note]
                    alternatives.append("\(rootName)6 (root)")
                }
            }
        }
        
        // Remove duplicates and limit to 3 alternatives
        return Array(Set(alternatives)).prefix(3).map { $0 }
    }
    
    // MARK: - Chord Progression Management
    
    func selectRandomProgression() {
        currentProgression = commonProgressions.randomElement()
        progressionProgress = 0
        showProgressionMode = true
        successfullyPlayedChords.removeAll()
        currentlyPlayingChordIndex = nil
        print("Selected random progression: \(currentProgression?.name ?? "none")")
    }
    
    func selectRandomSong() async {
        let top40Songs = [
            "Blinding Lights - The Weeknd",
            "Dance Monkey - Tones and I",
            "Shape of You - Ed Sheeran",
            "Uptown Funk - Mark Ronson ft. Bruno Mars",
            "Despacito - Luis Fonsi ft. Daddy Yankee",
            "See You Again - Wiz Khalifa ft. Charlie Puth",
            "Dark Horse - Katy Perry ft. Juicy J",
            "Happy - Pharrell Williams",
            "All of Me - John Legend",
            "Counting Stars - OneRepublic",
            "Stay With Me - Sam Smith",
            "Shake It Off - Taylor Swift",
            "Thinking Out Loud - Ed Sheeran",
            "Photograph - Ed Sheeran",
            "Blank Space - Taylor Swift",
            "Sugar - Maroon 5",
            "Shut Up and Dance - Walk the Moon",
            "Can't Stop the Feeling! - Justin Timberlake",
            "Cheap Thrills - Sia ft. Sean Paul",
            "Closer - The Chainsmokers ft. Halsey",
            "Stressed Out - Twenty One Pilots",
            "Panda - Desiigner",
            "One Dance - Drake ft. WizKid & Kyla",
            "Work - Rihanna ft. Drake",
            "Sorry - Justin Bieber",
            "Love Yourself - Justin Bieber",
            "Hello - Adele",
            "Roar - Katy Perry",
            "Firework - Katy Perry",
            "Just the Way You Are - Bruno Mars",
            "Grenade - Bruno Mars",
            "The Lazy Song - Bruno Mars",
            "Moves Like Jagger - Maroon 5 ft. Christina Aguilera",
            "Payphone - Maroon 5 ft. Wiz Khalifa",
            "We Found Love - Rihanna ft. Calvin Harris",
            "Call Me Maybe - Carly Rae Jepsen",
            "Somebody That I Used to Know - Gotye ft. Kimbra",
            "Rolling in the Deep - Adele",
            "Someone Like You - Adele"
        ]
        
        let randomSong = top40Songs.randomElement() ?? "Blinding Lights - The Weeknd"
        searchQuery = randomSong
        
        // Search for the random song
        await searchSongChords()
    }
    
    func resetProgression() {
        progressionProgress = 0
        successfullyPlayedChords.removeAll()
        currentlyPlayingChordIndex = nil
        print("Reset progression progress")
    }
    
    private func checkProgressionProgress() {
        guard let progression = currentProgression else { return }
        
        // Convert active notes to base note names (without octaves) for comparison
        let currentActiveNotes = Set(activeNotes.map { noteName in
            // Extract just the note name without octave (e.g., "C4" -> "C", "E5" -> "E")
            if let firstChar = noteName.first {
                if noteName.count > 1 && noteName[noteName.index(after: noteName.startIndex)] == "#" {
                    // Handle sharp notes like "C#4" -> "C#"
                    return String(noteName.prefix(2))
                } else {
                    // Handle natural notes like "C4" -> "C"
                    return String(firstChar)
                }
            }
            return noteName
        }.filter { !$0.isEmpty })
        
        print("Normalized active notes: \(currentActiveNotes)")
        
        DispatchQueue.main.async {
            var matchedAChord = false
            
            print("Checking progression progress...")
            print("Current active notes: \(currentActiveNotes)")
            print("Current progression: \(progression.name)")
            
            // First, check if we're playing any chord from the progression
            for (index, chord) in progression.chords.enumerated() {
                let targetNotes = Set(chord.notes)
                print("Chord \(index) (\(chord.name)): \(targetNotes)")
                
                if currentActiveNotes == targetNotes {
                    print("MATCH! Setting currentlyPlayingChordIndex to \(index)")
                    self.currentlyPlayingChordIndex = index
                    matchedAChord = true
                    
                    // If this is the target chord for progression, mark it as successfully played
                    if index == self.progressionProgress {
                        self.successfullyPlayedChords.insert(index)
                        // Advance progression if current chord is played
                        if self.progressionProgress < progression.chords.count - 1 {
                            self.progressionProgress += 1
                        } else {
                            // All chords played, reset or indicate completion
                            print("Progression completed!")
                        }
                    }
                    break // Found a match, no need to check other chords
                }
            }
            
            if !matchedAChord {
                print("No chord match found, setting currentlyPlayingChordIndex to nil")
                self.currentlyPlayingChordIndex = nil // No chord in progression is currently being played
            }
        }
    }
    
    // MARK: - OpenAI API Functions
    
    func setOpenAIAPIKey(_ apiKey: String) {
        openAIAPIKey = apiKey
        UserDefaults.standard.set(apiKey, forKey: "OpenAIAPIKey")
    }
    
    func getStoredAPIKey() -> String {
        return UserDefaults.standard.string(forKey: "OpenAIAPIKey") ?? ""
    }
    
    func searchSongChords() async {
        guard !searchQuery.isEmpty else { 
            print("Search query is empty")
            return 
        }
        
        // Check if API key is loaded
        let storedKey = getStoredAPIKey()
        guard !storedKey.isEmpty else {
            await MainActor.run {
                searchError = "Please enter your OpenAI API key in Settings first"
                isSearching = false
            }
            print("No API key found")
            return
        }
        
        // Update the instance variable
        openAIAPIKey = storedKey
        
        await MainActor.run {
            isSearching = true
            searchError = ""
            searchResults = []
        }
        
        print("Starting search for: '\(searchQuery)'")
        print("Using API key: \(String(storedKey.prefix(8)))...")
        
        let prompt = """
        You are a music theory expert and professional pianist. For the song "\(searchQuery)", provide ONLY a valid JSON object with BOTH the chord progression AND the specific left-hand voicings that pianists actually play in recordings, PLUS the main melody notes.

        IMPORTANT: Return ONLY the JSON object, no other text, no explanations, no markdown formatting.

        The JSON must follow this EXACT structure:
        {
          "name": "Song Title - Artist",
          "chords": [
            {
              "name": "Em",
              "notes": ["E", "G", "B"],
              "midiNotes": [64, 67, 71],
              "leftHandVoicing": ["E", "B"],
              "voicingDescription": "Root + 5th in left hand"
            },
            {
              "name": "G",
              "notes": ["G", "B", "D"],
              "midiNotes": [67, 71, 74],
              "leftHandVoicing": ["G", "D"],
              "voicingDescription": "Root + 5th in left hand"
            }
          ],
          "melodyNotes": ["E", "G", "A", "B", "D", "E", "G", "A"]
        }

        Rules:
        - Use standard chord notation (C, Am, F, G, Em, Dm, etc.)
        - Include 4-8 chords for the main progression
        - Each chord must have exactly 3 notes (triads)
        - midiNotes should be the actual MIDI note numbers (60 = middle C)
        - leftHandVoicing should be the specific 2-3 notes pianists play in their left hand
        - Common left-hand patterns: ["Root", "5th"] or ["Root", "5th", "Octave"] or ["Root", "3rd"]
        - voicingDescription should explain the left-hand pattern (e.g., "Root + 5th", "Root + 3rd", "Root + 5th + Octave")
        - melodyNotes should be the main melody line notes (8-16 notes, use standard note names like C, D, E, F, G, A, B)
        - Focus on what's actually played in recordings, not just the theoretical progression
        - Return ONLY the JSON, nothing else
        """
        
        let requestBody: [String: Any] = [
            "model": openAIModel,
            "messages": [
                ["role": "system", "content": "You are a music theory expert. Always respond with valid JSON only, no other text."],
                ["role": "user", "content": prompt]
            ],
            "max_tokens": 500,
            "temperature": 0.1,
            "response_format": ["type": "json_object"]
        ]
        
        guard let url = URL(string: openAIBaseURL) else {
            await MainActor.run {
                searchError = "Invalid API URL: \(openAIBaseURL)"
                isSearching = false
            }
            print("Invalid URL: \(openAIBaseURL)")
            return
        }
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            await MainActor.run {
                searchError = "Failed to create request data"
                isSearching = false
            }
            print("Failed to serialize request body")
            return
        }
        
        print("Request URL: \(url)")
        print("Request body: \(String(data: jsonData, encoding: .utf8) ?? "Failed to encode")")
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(openAIAPIKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData
        
        do {
            print("Sending request to OpenAI...")
            let (data, response) = try await URLSession.shared.data(for: request)
            
            print("Received response with \(data.count) bytes")
            
            guard let httpResponse = response as? HTTPURLResponse else {
                await MainActor.run {
                    searchError = "Invalid response type from server"
                    isSearching = false
                }
                print("Response is not HTTP response")
                return
            }
            
            print("HTTP Status Code: \(httpResponse.statusCode)")
            
            guard httpResponse.statusCode == 200 else {
                let responseString = String(data: data, encoding: .utf8) ?? "No response data"
                print("HTTP Error \(httpResponse.statusCode): \(responseString)")
                
                await MainActor.run {
                    searchError = "API request failed with status \(httpResponse.statusCode). \(responseString)"
                    isSearching = false
                }
                return
            }
            
            let responseString = String(data: data, encoding: .utf8) ?? ""
            print("OpenAI Response: \(responseString)")
            
            // Try to parse the response directly as JSON first
            if let progression = parseChordProgression(from: responseString) {
                await MainActor.run {
                    searchResults = [progression]
                    searchError = ""
                    isSearching = false
                }
                print("Successfully parsed chord progression")
                return
            }
            
            // If direct parsing fails, try to extract JSON from the response
            if let jsonStart = responseString.range(of: "{"),
               let jsonEnd = responseString.range(of: "}", options: .backwards) {
                let jsonString = String(responseString[jsonStart.lowerBound...jsonEnd.upperBound])
                print("Extracted JSON: \(jsonString)")
                
                if let progression = parseChordProgression(from: jsonString) {
                    await MainActor.run {
                        searchResults = [progression]
                        searchError = ""
                        isSearching = false
                    }
                    print("Successfully parsed extracted JSON")
                    return
                }
            }
            
            await MainActor.run {
                searchError = "Failed to parse chord progression. Response: \(responseString.prefix(200))"
                isSearching = false
            }
            print("Failed to parse response")
            
        } catch {
            print("Network error: \(error.localizedDescription)")
            await MainActor.run {
                searchError = "Search failed: \(error.localizedDescription)"
                isSearching = false
            }
        }
    }
    
    private func parseChordProgression(from jsonString: String) -> ChordProgression? {
        print("Attempting to parse: \(jsonString)")
        
        guard let data = jsonString.data(using: .utf8) else {
            print("Failed to convert string to data")
            return nil
        }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data)
            print("Successfully parsed JSON: \(json)")
            
            // Check if this is an OpenAI API response and extract the content
            if let jsonDict = json as? [String: Any],
               let choices = jsonDict["choices"] as? [[String: Any]],
               let firstChoice = choices.first,
               let message = firstChoice["message"] as? [String: Any],
               let content = message["content"] as? String {
                
                print("Found OpenAI API response, extracting content: \(content)")
                
                // Now parse the actual chord data from the content
                return parseChordDataFromContent(content)
            }
            
            // If it's not an OpenAI API response, try to parse it directly as chord data
            return parseChordDataFromContent(jsonString)
            
        } catch {
            print("JSON parsing error: \(error)")
            return nil
        }
    }
    
    private func parseChordDataFromContent(_ content: String) -> ChordProgression? {
        print("Parsing chord data from content: \(content)")
        
        guard let data = content.data(using: .utf8) else {
            print("Failed to convert content to data")
            return nil
        }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data)
            print("Successfully parsed chord data JSON: \(json)")
            
            guard let chordData = json as? [String: Any] else {
                print("Chord data JSON is not a dictionary")
                return nil
            }
            
            guard let name = chordData["name"] as? String else {
                print("Missing or invalid 'name' field")
                return nil
            }
            
            guard let chordsArray = chordData["chords"] as? [[String: Any]] else {
                print("Missing or invalid 'chords' field")
                return nil
            }
            
            print("Found \(chordsArray.count) chords")
            
            var chords: [Chord] = []
            
            for (index, chordDict) in chordsArray.enumerated() {
                print("Processing chord \(index): \(chordDict)")
                
                guard let chordName = chordDict["name"] as? String else {
                    print("Chord \(index) missing 'name' field")
                    continue
                }
                
                guard let notesArray = chordDict["notes"] as? [String] else {
                    print("Chord \(index) missing 'notes' field")
                    continue
                }
                
                guard let midiNotesArray = chordDict["midiNotes"] as? [Int] else {
                    print("Chord \(index) missing 'midiNotes' field")
                    continue
                }
                
                let chord = Chord(
                    name: chordName, 
                    notes: notesArray, 
                    midiNotes: midiNotesArray,
                    leftHandVoicing: chordDict["leftHandVoicing"] as? [String],
                    voicingDescription: chordDict["voicingDescription"] as? String
                )
                chords.append(chord)
                print("Successfully created chord: \(chordName) with notes: \(notesArray) and left-hand voicing: \(chordDict["leftHandVoicing"] ?? "none")")
            }
            
            guard !chords.isEmpty else {
                print("No valid chords found")
                return nil
            }
            
            let progression = ChordProgression(
                name: name, 
                chords: chords, 
                chordProgressionNotation: generateChordProgressionNotation(chords),
                isPerformanceVoicing: true,
                performanceNotes: "Performance voicings from AI analysis",
                melodyNotes: chordData["melodyNotes"] as? [String]
            )
            print("Successfully created progression: \(name) with \(chords.count) chords")
            return progression
            
        } catch {
            print("Chord data JSON parsing error: \(error)")
            return nil
        }
    }
    
    private func generateChordProgressionNotation(_ chords: [Chord]) -> String {
        var notation = ""
        for (index, chord) in chords.enumerated() {
            if index > 0 {
                notation += " - "
            }
            notation += chord.name
        }
        return notation
    }
    
    func selectSearchResult(_ progression: ChordProgression) {
        currentProgression = progression
        progressionProgress = 0
        showProgressionMode = true
        searchResults = []
        searchQuery = ""
    }
    
    // MARK: - Helper Functions
    
    deinit {
        // Stop all notes
        for note in activeNotePlayers.keys {
            stopNote(note: note)
        }
        
        if midiClient != 0 {
            MIDIClientDispose(midiClient)
        }
    }
    
    // MARK: - Favorites Management
    
    func toggleFavorite(for progression: ChordProgression) {
        if let index = favoriteProgressions.firstIndex(where: { $0.chordProgressionNotation == progression.chordProgressionNotation }) {
            favoriteProgressions.remove(at: index)
            favoriteSongNames.removeValue(forKey: progression.chordProgressionNotation)
            print("Removed from favorites: \(progression.chordProgressionNotation)")
        } else {
            favoriteProgressions.append(progression)
            // Add song name to the list for this progression
            if favoriteSongNames[progression.chordProgressionNotation] == nil {
                favoriteSongNames[progression.chordProgressionNotation] = []
            }
            favoriteSongNames[progression.chordProgressionNotation]?.append(progression.name)
            print("Added to favorites: \(progression.chordProgressionNotation)")
        }
        saveFavorites()
    }
    
    func isFavorite(_ progression: ChordProgression) -> Bool {
        return favoriteProgressions.contains { $0.chordProgressionNotation == progression.chordProgressionNotation }
    }
    
    private func saveFavorites() {
        if let encoded = try? JSONEncoder().encode(favoriteProgressions) {
            UserDefaults.standard.set(encoded, forKey: "favoriteProgressions")
        }
        if let encodedSongNames = try? JSONEncoder().encode(favoriteSongNames) {
            UserDefaults.standard.set(encodedSongNames, forKey: "favoriteSongNames")
        }
        print("Favorites saved.")
    }
    
    private func loadFavorites() {
        if let savedProgressions = UserDefaults.standard.data(forKey: "favoriteProgressions") {
            if let decodedProgressions = try? JSONDecoder().decode([ChordProgression].self, from: savedProgressions) {
                self.favoriteProgressions = decodedProgressions
                print("Favorites loaded: \(decodedProgressions.count) progressions.")
            }
        }
        if let savedSongNames = UserDefaults.standard.data(forKey: "favoriteSongNames") {
            if let decodedSongNames = try? JSONDecoder().decode([String: [String]].self, from: savedSongNames) {
                self.favoriteSongNames = decodedSongNames
                print("Song names loaded for favorites.")
            }
        }
    }
}

struct MIDIDevice: Identifiable, Hashable {
    let id: MIDIDeviceRef
    let name: String
    let sourceRef: MIDIEndpointRef
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: MIDIDevice, rhs: MIDIDevice) -> Bool {
        return lhs.id == rhs.id
    }
}

// MIDI callback function
func midiInputCallback(packetList: UnsafePointer<MIDIPacketList>, readProcRefCon: UnsafeMutableRawPointer?, srcConnRefCon: UnsafeMutableRawPointer?) {
    let midiManager = Unmanaged<MIDIManager>.fromOpaque(readProcRefCon!).takeUnretainedValue()
    let packetListPointer = UnsafeMutablePointer<MIDIPacketList>(mutating: packetList)
    let packet = packetListPointer.pointee.packet
    
    var currentPacket = packet
    for _ in 0..<packetListPointer.pointee.numPackets {
        let status = currentPacket.data.0
        let command = status & 0xF0
        
        switch command {
        case 0x90: // Note On
            let note = currentPacket.data.1
            let velocity = currentPacket.data.2
            if velocity > 0 {
                print("Note On: \(note) with velocity \(velocity)")
                midiManager.handleNoteOn(note: note, velocity: velocity)
            } else {
                print("Note Off (velocity 0): \(note)")
                midiManager.handleNoteOff(note: note)
            }
        case 0x80: // Note Off
            let note = currentPacket.data.1
            print("Note Off command: \(note)")
            midiManager.handleNoteOff(note: note)
        default:
            break
        }
        
        currentPacket = MIDIPacketNext(&currentPacket).pointee
    }
}
