
import SwiftUI

struct ResultView: View {
    var score: Int
    var total: Int
    var onRestart: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Game Over!")
                .font(.largeTitle)
            
            Text("You scored \(score) out of \(total)")
                .font(.title2)
            
            Button(action: onRestart) {
                Text("Play Again")
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.horizontal, 40)
        }
    }
}
