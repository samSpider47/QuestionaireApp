

import SwiftUI


struct ScheduleView: View {
    @Binding var scheduledDate: Date
    var onSave: () -> Void
    
    @State private var hourTens: Int = 0
    @State private var hourOnes: Int = 0
    @State private var minuteTens: Int = 0
    @State private var minuteOnes: Int = 1
    @State private var secondTens: Int = 0
    @State private var secondOnes: Int = 0
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
           CustomHeaderView()
            
            // Card container
            VStack(spacing: 15) {
                // Countdown bubble aligned left
                HStack {
                    Text("00:10")
                        .font(.caption)
                        .foregroundColor(.white)
                        .frame(minWidth:50,minHeight: 30)
                        .padding(6)
                        .background(Color.black)
                        .cornerRadius(6)
                        .padding([.top, .leading], -15)
                    
                    Spacer()

                    Text("FLAGS CHALLENGE")
                        .font(.title3)
                        .fontWeight(.heavy)
                        .foregroundColor(Color(hex: "#FF7043"))
                        .shadow(color: Color.black.opacity(0.5), radius: 1, x: 0, y: 1)
                    Spacer()

                }
                
                // Subtitle
                HStack(spacing: 4) {
                    Text("CHALLENGE")
                        .font(.headline)
                        .foregroundColor(.black)
                    Text("SCHEDULE")
                        .font(.headline)
                        .bold()
                        .background(Color.black.opacity(0.1))
                }
                
                // Time pickers row (two boxes per unit)
                HStack(spacing: 24) {
                    doubleTimeBox(label: "Hour", tens: $hourTens, ones: $hourOnes)
                    doubleTimeBox(label: "Minute", tens: $minuteTens, ones: $minuteOnes)
                    doubleTimeBox(label: "Second", tens: $secondTens, ones: $secondOnes)
                }
                
                // Save button
                Button(action: {
                    let hours = (hourTens * 10) + hourOnes
                    let minutes = (minuteTens * 10) + minuteOnes
                    let seconds = (secondTens * 10) + secondOnes
                    
                    let now = Date()
                    let totalSeconds = (hours * 3600) + (minutes * 60) + seconds
                    scheduledDate = now.addingTimeInterval(TimeInterval(totalSeconds))
                    
                    onSave()
                }) {
                    Text("Save")
                        .fontWeight(.bold)
                        .frame(idealWidth: 60, idealHeight: 30)
                        .padding()
                        .background(Color(hex: "#FF7043"))
                        .foregroundColor(.white)
                        .cornerRadius(5)
                }
                .padding(.horizontal)
                
            }
            .padding()
            .background(Color.gray.opacity(0.15))
            .cornerRadius(8)
            .shadow(color: Color.gray.opacity(0.5), radius: 4, x: 0, y: 2)
            .padding()
        }
        Spacer()
    }
    
    // Two boxes for a time unit
    private func doubleTimeBox(label: String, tens: Binding<Int>, ones: Binding<Int>) -> some View {
        VStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.black)
            
            HStack(spacing: 4) {
                TextField("0", value: tens, formatter: NumberFormatter())
                    .keyboardType(.numberPad)
                    .frame(width: 40, height: 40)
                    .background(Color(hex: "#D9D9D9"))
                    .cornerRadius(3)
                    .multilineTextAlignment(.center)
                
                TextField("0", value: ones, formatter: NumberFormatter())
                    .keyboardType(.numberPad)
                    .frame(width: 40, height: 40)
                    .background(Color(hex: "#D9D9D9"))
                    .cornerRadius(3)
                    .multilineTextAlignment(.center)
            }
        }
    }
}

// HEX color helper
extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        _ = scanner.scanString("#")
        
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)
        
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8) & 0xFF) / 255
        let b = Double(rgb & 0xFF) / 255
        
        self.init(red: r, green: g, blue: b)
    }
}







