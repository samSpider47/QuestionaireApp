
import SwiftUI

struct LandingView: View {
    var onStart: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Flag Quiz")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Button(action: onStart) {
                Text("Start Game")
                    .font(.title2)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.horizontal, 40)
        }
    }
}

