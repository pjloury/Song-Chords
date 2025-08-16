//
//  ContentView.swift
//  Song Chords
//
//  Created by PJ Loury on 8/15/25.
//

import SwiftUI
import CoreMIDI

struct ContentView: View {
    @StateObject private var midiManager = MIDIManager()
    @State private var showSideMenu = false
    
    var body: some View {
        HStack(spacing: 0) {
            // Main Content
            VStack(spacing: 20) {
                // Header with menu button
                HStack {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showSideMenu.toggle()
                        }
                    }) {
                        Image(systemName: "line.3.horizontal")
                            .font(.title)
                            .foregroundColor(.blue)
                            .padding(8)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                    }
                    .buttonStyle(.borderless)
                    .help("Open Settings")
                    
                    Spacer()
                    
                    Text("Song Chords")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Spacer()
                    
                    // Placeholder to balance the layout
                    Color.clear
                        .frame(width: 44, height: 44)
                }
                
                // Song Search and Chord Progression Options (Mutually Exclusive)
                VStack(spacing: 15) {
                    // Song Search with OpenAI
                    VStack(spacing: 12) {
                        Text("🎵 Choose a Chord Progression")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 12) {
                            // Search Bar (Narrower)
                            HStack {
                                TextField("Search for a song...", text: $midiManager.searchQuery)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(maxWidth: 300)
                                    .onSubmit {
                                        Task {
                                            await midiManager.searchSongChords()
                                        }
                                    }
                                
                                Button("Search") {
                                    Task {
                                        await midiManager.searchSongChords()
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(midiManager.isSearching)
                                
                                Text("OR")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 8)
                                
                                Button("Random Progression") {
                                    midiManager.selectRandomProgression()
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.orange)
                                
                                Button("Random Song") {
                                    Task {
                                        await midiManager.selectRandomSong()
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.purple)
                            }
                            
                            if midiManager.isSearching {
                                ProgressView("Searching...")
                                    .progressViewStyle(.circular)
                            }
                            
                            if !midiManager.searchError.isEmpty {
                                Text(midiManager.searchError)
                                    .foregroundColor(.red)
                                    .font(.caption)
                            }
                            
                            // Search Results
                            if !midiManager.searchResults.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Search Results:")
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    
                                    ForEach(midiManager.searchResults, id: \.name) { progression in
                                        Button(action: {
                                            midiManager.currentProgression = progression
                                            midiManager.progressionProgress = 0
                                            midiManager.showProgressionMode = true
                                            midiManager.searchResults = [] // Clear results after selection
                                            midiManager.successfullyPlayedChords.removeAll() // Reset highlighting
                                        }) {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Text(progression.name)
                                                    .font(.body)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(.primary)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                
                                                Text("Progression: \(progression.chordProgressionNotation)")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                
                                                Text("Chords: \(progression.chords.map { $0.name }.joined(separator: " - "))")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                            }
                                            .padding(.vertical, 8)
                                            .padding(.horizontal, 12)
                                            .background(Color.blue.opacity(0.1))
                                            .cornerRadius(8)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.top, 10)
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                }
                
                // Chord Progression Practice
                if midiManager.showProgressionMode {
                    VStack(spacing: 15) {
                        VStack(spacing: 8) {
                            Text("Practice Mode: \(midiManager.currentProgression?.name ?? "")")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            
                            if let progression = midiManager.currentProgression {
                                HStack {
                                    Text("Progression: \(progression.chordProgressionNotation)")
                                        .font(.title3)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                    
                                    Spacer()
                                    
                                    Button(action: {
                                        midiManager.toggleFavorite(for: progression)
                                    }) {
                                        Image(systemName: midiManager.isFavorite(progression) ? "star.fill" : "star")
                                            .foregroundColor(midiManager.isFavorite(progression) ? .yellow : .gray)
                                            .font(.title2)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                                
                                // Performance notes (if available)
                                if let performanceNotes = progression.performanceNotes, !performanceNotes.isEmpty {
                                    Text(performanceNotes)
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                        .italic()
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 20)
                                }
                                
                                // View mode toggle
                                HStack(spacing: 15) {
                                    Button("Show Progression") {
                                        midiManager.showProgressionView()
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(midiManager.showPerformanceVoicings ? .secondary : .blue)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(midiManager.showPerformanceVoicings ? Color.clear : Color.blue.opacity(0.2))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(midiManager.showPerformanceVoicings ? Color.secondary : Color.blue, lineWidth: 2)
                                    )
                                    
                                    Button("Show Performance") {
                                        midiManager.showPerformanceView()
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(midiManager.showPerformanceVoicings ? .orange : .secondary)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(midiManager.showPerformanceVoicings ? Color.orange.opacity(0.2) : Color.clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(midiManager.showPerformanceVoicings ? Color.orange : Color.secondary, lineWidth: 2)
                                    )
                                }
                                .padding(.top, 5)
                            }
                        }
                        
                        // Horizontal chord display with melody notes side-by-side
                        HStack(spacing: 20) {
                            // Chord progression section
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 15) {
                                    ForEach(Array(midiManager.currentProgression?.chords.enumerated() ?? [].enumerated()), id: \.offset) { index, chord in
                                        let isCurrentlyPlaying = index == midiManager.currentlyPlayingChordIndex
                                        let isSuccessfullyPlayed = midiManager.successfullyPlayedChords.contains(index)
                                        
                                        VStack(spacing: 8) {
                                            // Chord name - always show with proper highlighting
                                            Text(chord.name)
                                                .font(.title2)
                                                .fontWeight(.bold)
                                                .foregroundColor(isCurrentlyPlaying ? .yellow : (isSuccessfullyPlayed ? .white : .primary))
                                            
                                            // Chord notes - always show
                                            HStack(spacing: 6) {
                                                ForEach(chord.notes, id: \.self) { note in
                                                    Text(note)
                                                        .font(.caption)
                                                        .fontWeight(.semibold)
                                                        .padding(.horizontal, 8)
                                                        .padding(.vertical, 4)
                                                        .background(Color.blue.opacity(0.3))
                                                        .cornerRadius(4)
                                                }
                                            }
                                            
                                            // Left-hand voicing (show only in performance mode)
                                            if midiManager.showPerformanceVoicings, let leftHandVoicing = chord.leftHandVoicing, !leftHandVoicing.isEmpty {
                                                VStack(spacing: 4) {
                                                    Text("Left Hand:")
                                                        .font(.caption)
                                                        .foregroundColor(.secondary)
                                                    
                                                    HStack(spacing: 6) {
                                                        ForEach(leftHandVoicing, id: \.self) { note in
                                                            Text(note)
                                                                .font(.caption)
                                                                .fontWeight(.semibold)
                                                                .padding(.horizontal, 8)
                                                                .padding(.vertical, 4)
                                                                .background(Color.orange.opacity(0.3))
                                                                .cornerRadius(4)
                                                        }
                                                    }
                                                    
                                                    if let voicingDescription = chord.voicingDescription {
                                                        Text(voicingDescription)
                                                            .font(.caption2)
                                                            .foregroundColor(.secondary)
                                                            .italic()
                                                    }
                                                }
                                            }
                                            
                                            // Progression notation - always show both letter and numerical format
                                            if let progression = midiManager.currentProgression {
                                                let notationComponents = progression.chordProgressionNotation.components(separatedBy: "-")
                                                if index < notationComponents.count {
                                                    VStack(spacing: 4) {
                                                        // Numerical notation (I, V, vi, IV)
                                                        Text(notationComponents[index])
                                                            .font(.title3)
                                                            .fontWeight(.bold)
                                                            .foregroundColor(.blue)
                                                            .padding(.horizontal, 12)
                                                            .padding(.vertical, 6)
                                                            .background(Color.blue.opacity(0.1))
                                                            .cornerRadius(6)
                                                        
                                                        // Letter notation (C, G, Am, F) - only show once
                                                        Text(chord.name)
                                                            .font(.caption)
                                                            .fontWeight(.semibold)
                                                            .foregroundColor(.secondary)
                                                            .padding(.horizontal, 8)
                                                            .padding(.vertical, 2)
                                                            .background(Color.gray.opacity(0.1))
                                                            .cornerRadius(4)
                                                    }
                                                } else {
                                                    // Fallback if notation components don't match chord count
                                                    VStack(spacing: 4) {
                                                        Text("?")
                                                            .font(.title3)
                                                            .fontWeight(.bold)
                                                            .foregroundColor(.blue)
                                                            .padding(.horizontal, 12)
                                                            .padding(.vertical, 6)
                                                            .background(Color.blue.opacity(0.1))
                                                            .cornerRadius(6)
                                                        
                                                        Text(chord.name)
                                                            .font(.caption)
                                                            .fontWeight(.semibold)
                                                            .foregroundColor(.secondary)
                                                            .padding(.horizontal, 8)
                                                            .padding(.vertical, 2)
                                                            .background(Color.gray.opacity(0.1))
                                                            .cornerRadius(4)
                                                    }
                                                }
                                            }
                                        }
                                        .padding(.vertical, 12)
                                        .padding(.horizontal, 16)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(isCurrentlyPlaying ? Color.green.opacity(0.4) : (isSuccessfullyPlayed ? Color.green.opacity(0.3) : Color.clear))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .stroke(isCurrentlyPlaying ? Color.yellow : Color.clear, lineWidth: 3)
                                                )
                                        )
                                        .frame(height: 120)
                                        .frame(minWidth: 120)
                                        .multilineTextAlignment(.center)
                                        .frame(maxWidth: .infinity, alignment: .center)
                                    }
                                }
                                .padding(.horizontal, 20)
                            }
                            
                            // Melody notes section - side-by-side with chords
                            if let progression = midiManager.currentProgression, let melodyNotes = progression.melodyNotes, !melodyNotes.isEmpty {
                                VStack(spacing: 12) {
                                    Text("Melody Notes")
                                        .font(.headline)
                                        .foregroundColor(.purple)
                                        .fontWeight(.bold)
                                    
                                    // Responsive grid that adapts to available width
                                    GeometryReader { geometry in
                                        let availableWidth = geometry.size.width - 40 // Account for padding
                                        let columns = max(1, Int(availableWidth / 80)) // Each note needs ~80px width
                                        
                                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
                                            ForEach(Array(melodyNotes.enumerated()), id: \.offset) { index, note in
                                                Text(note)
                                                    .font(.title3)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(.purple)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 6)
                                                    .background(
                                                        RoundedRectangle(cornerRadius: 6)
                                                            .fill(Color.purple.opacity(0.1))
                                                            .overlay(
                                                                RoundedRectangle(cornerRadius: 6)
                                                                    .stroke(Color.purple.opacity(0.3), lineWidth: 2)
                                                            )
                                                    )
                                            }
                                        }
                                    }
                                    .frame(height: 120) // Fixed height to prevent layout shifts
                                }
                                .padding()
                                .background(Color.purple.opacity(0.05))
                                .cornerRadius(12)
                                .frame(minWidth: 200, maxWidth: .infinity) // Ensure minimum width for melody notes
                            }
                        }
                        
                        Button("Reset Progression") {
                            midiManager.resetProgression()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                }
                
                // Current Playing Status
                VStack(spacing: 15) {
                    Text("Current Playing Status")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    HStack(spacing: 20) {
                        // Active Notes Display
                        VStack(spacing: 8) {
                            Text("Active Notes")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            if midiManager.activeNotes.isEmpty {
                                Text("No keys pressed")
                                    .foregroundColor(.secondary)
                                    .italic()
                            } else {
                                HStack(spacing: 8) {
                                    ForEach(midiManager.activeNotes, id: \.self) { note in
                                        Text(note)
                                            .font(.title2)
                                            .fontWeight(.semibold)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Color.blue.opacity(0.2))
                                            .cornerRadius(8)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 80)
                        
                        // Current Chord Display
                        VStack(spacing: 8) {
                            Text("Current Chord")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            if midiManager.currentChord.isEmpty {
                                Text("Play some notes to see the chord")
                                    .foregroundColor(.secondary)
                                    .italic()
                            } else {
                                VStack(spacing: 4) {
                                    Text(midiManager.currentChord)
                                        .font(.title)
                                        .fontWeight(.bold)
                                        .foregroundColor(.primary)
                                    
                                    Text(midiManager.chordType)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 80)
                    }
                }
                .padding()
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
                .frame(minHeight: 140)
                
                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity)
            
            // Side Menu
            if showSideMenu {
                VStack(spacing: 20) {
                    // Header
                    HStack {
                        Text("Settings")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Spacer()
                        
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                showSideMenu.toggle()
                            }
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.borderless)
                    }
                    
                    // MIDI Device Setup
                    VStack(alignment: .leading, spacing: 15) {
                        Text("MIDI Device Setup")
                            .font(.headline)
                        
                        VStack(spacing: 10) {
                            HStack {
                                Text("Status:")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Circle()
                                    .fill(midiManager.isConnected ? Color.green : Color.red)
                                    .frame(width: 8, height: 8)
                                
                                Text(midiManager.isConnected ? "Connected" : "Disconnected")
                                    .font(.subheadline)
                                    .foregroundColor(midiManager.isConnected ? .green : .red)
                                
                                Spacer()
                                
                                Button("🔄") {
                                    midiManager.refreshMIDIDevices()
                                }
                                .buttonStyle(.borderless)
                                .help("Refresh MIDI devices")
                            }
                            
                            if !midiManager.availableDevices.isEmpty {
                                VStack(spacing: 8) {
                                    ForEach(midiManager.availableDevices, id: \.id) { device in
                                        HStack {
                                            Circle()
                                                .fill(midiManager.connectedDevices.contains(where: { $0.id == device.id }) ? Color.green : Color.red)
                                                .frame(width: 8, height: 8)
                                            
                                            Text(device.name)
                                                .font(.subheadline)
                                            
                                            Spacer()
                                            
                                            if midiManager.connectedDevices.contains(where: { $0.id == device.id }) {
                                                Text("Connected")
                                                    .font(.caption)
                                                    .foregroundColor(.green)
                                            } else {
                                                Button("Connect") {
                                                    midiManager.connectToDevice(device)
                                                }
                                                .buttonStyle(.bordered)
                                                .controlSize(.small)
                                            }
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color(NSColor.controlBackgroundColor))
                                        .cornerRadius(6)
                                    }
                                }
                            }
                            
                            if !midiManager.audioStatus.isEmpty {
                                Text("Audio: \(midiManager.audioStatus)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                    
                    // OpenAI API Key Management
                    VStack(alignment: .leading, spacing: 15) {
                        Text("OpenAI API Key")
                            .font(.headline)
                        
                        VStack(spacing: 10) {
                            HStack {
                                Text("Status:")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Circle()
                                    .fill(midiManager.getStoredAPIKey().isEmpty ? Color.red : Color.green)
                                    .frame(width: 8, height: 8)
                                
                                Text(midiManager.getStoredAPIKey().isEmpty ? "Not Set" : "Configured")
                                    .font(.subheadline)
                                    .foregroundColor(midiManager.getStoredAPIKey().isEmpty ? .red : .green)
                            }
                            
                            SecureField("sk-...", text: Binding(
                                get: { midiManager.getStoredAPIKey() },
                                set: { midiManager.setOpenAIAPIKey($0) }
                            ))
                            .textFieldStyle(.roundedBorder)
                            
                            Text("Get your API key from [openai.com](https://openai.com/api/)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                    
                    // Favorites Management
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Favorites")
                            .font(.headline)
                        
                        if midiManager.favoriteProgressions.isEmpty {
                            Text("No favorites yet. Click the ⭐ on any progression to add it here!")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .italic()
                        } else {
                            VStack(spacing: 8) {
                                ForEach(midiManager.favoriteProgressions, id: \.chordProgressionNotation) { progression in
                                    Button(action: {
                                        midiManager.currentProgression = progression
                                        midiManager.progressionProgress = 0
                                        midiManager.showProgressionMode = true
                                        midiManager.successfullyPlayedChords.removeAll() // Reset highlighting
                                        showSideMenu = false // Close side menu after selection
                                    }) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            // Title line - progression notation
                                            Text(progression.chordProgressionNotation)
                                                .font(.body)
                                                .fontWeight(.semibold)
                                                .foregroundColor(.primary)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                            
                                            // Subtitle line with letter and number notation
                                            HStack(spacing: 12) {
                                                Text("Letters: \(progression.chords.map { $0.name }.joined(separator: " - "))")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                
                                                Text("Numbers: \(progression.chordProgressionNotation)")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            
                                            // Song names line - show which songs use this progression
                                            if let songNames = midiManager.favoriteSongNames[progression.chordProgressionNotation], !songNames.isEmpty {
                                                Text("Songs: (\(songNames.joined(separator: ", ")))")
                                                    .font(.caption)
                                                    .foregroundColor(.blue)
                                                    .italic()
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                            }
                                        }
                                        .padding(.vertical, 8)
                                        .padding(.horizontal, 12)
                                        .background(Color.yellow.opacity(0.1))
                                        .cornerRadius(8)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                    
                    Spacer()
                }
                .padding()
                .frame(width: 350)
                .background(Color(NSColor.windowBackgroundColor))
                .transition(.move(edge: .trailing))
            }
        }
        .padding()
        .frame(minWidth: 800, minHeight: 700)
    }
}

#Preview {
    ContentView()
}
