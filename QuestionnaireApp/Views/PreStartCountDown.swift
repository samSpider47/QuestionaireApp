
import SwiftUI
import Combine


struct PreStartCountdownView: View {
    let countdownString: String

    var body: some View {
        VStack(spacing: 0) {
           
            CustomHeaderView()
            
            // Card container
            VStack(spacing: 16) {
                // Top row with bubble + title
                HStack {
                    Text(countdownString)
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

                // Countdown section
                VStack(spacing: 8) {
                    Text("WILL START IN")
                        .font(.headline)
                        .foregroundColor(.black)

                    Text(countdownString)
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .shadow(color: Color.gray.opacity(0.1), radius: 4, x: 0, y: 2)
            .padding()
        }
        Spacer()
    }
}





