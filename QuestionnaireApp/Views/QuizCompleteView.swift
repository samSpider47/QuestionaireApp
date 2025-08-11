
import SwiftUI

struct QuizCompleteView: View {
    let score: Int
    let totalQuestions: Int
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: 5) {
            
            CustomHeaderView()

            Spacer().frame(height:3)
            
            HStack {
                Text("00:10")
                    .font(.caption)
                    .foregroundColor(.white)
                    .frame(minWidth:50,minHeight: 30)
                    .padding(6)
                    .background(Color.black)
                    .cornerRadius(6)
                    .padding([.top, .leading], -5)
                
                Spacer()

                Text("FLAGS CHALLENGE")
                    .font(.title3)
                    .fontWeight(.heavy)
                    .foregroundColor(Color(hex: "#FF7043"))
                    .shadow(color: Color.black.opacity(0.5), radius: 1, x: 0, y: 1)
                Spacer()

            }

            VStack {
                HStack {
                    Text("SCORE:")
                        .font(.title2)
                        .foregroundColor(Color(hex: "#FF7043"))
                    let finalScore = "\(score)" + "/" + "\(totalQuestions)"
                    Text(finalScore)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.black)
                }
                
            }.frame(height:120)
            

             /*  Button(action: onRestart) {
                Text("Play Again")
                    .padding()
                    .frame(maxWidth: 140,maxHeight: 30)
                    .background(Color(hex: "#FF7043"))
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }*/
        }.background(Color.gray.opacity(0.1))
        Spacer()
    }
    
}
  
