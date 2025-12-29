import SwiftUI

// MARK: - [Model] 解決 Swift 6 併發安全性錯誤
// 將資料模型移出 ContentView 之外，並標記為 Sendable
struct WeatherData: Codable, Sendable {
    let daily: Daily
}

struct Daily: Codable, Sendable {
    let time: [String]
    let temperature_2m_max: [Double]
}

struct WeatherItem: Identifiable, Sendable {
    let id = UUID()
    let date: String
    let temp: Double
    
    // UX: 根據溫度給予圖示
    var icon: String {
        temp > 25 ? "sun.max.fill" : "cloud.sun.fill"
    }
}

// MARK: - [View] 資深 UI/UX 優化版
struct ContentView: View {
    @State private var weatherItems: [WeatherItem] = []
    @State private var isLoading = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 背景：現代感天空漸層
                LinearGradient(gradient: Gradient(colors: [Color.blue.opacity(0.2), Color.white]),
                               startPoint: .top,
                               endPoint: .bottom)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if weatherItems.isEmpty && !isLoading {
                        // Empty State: 導引使用者
                        VStack(spacing: 20) {
                            Image(systemName: "cloud.sun.rain.fill")
                                .font(.system(size: 100))
                                .foregroundStyle(.blue.gradient)
                                .shadow(radius: 5)
                            Text("準備好查看一周天氣了嗎？")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxHeight: .infinity)
                    } else {
                        // 優化後的列表 (類卡片設計)
                        ScrollView {
                            LazyVStack(spacing: 16) {
                                ForEach(weatherItems) { item in
                                    weatherCard(for: item)
                                }
                            }
                            .padding(.top, 20)
                            .padding(.horizontal)
                        }
                    }
                    
                    // 優化後的按鈕
                    Button(action: {
                        // 修正截圖 4 的 Task 歧義問題
                        _Concurrency.Task {
                            await fetchWeather()
                        }
                    }) {
                        HStack {
                            if isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "sparkles")
                                Text("獲取最新預報")
                            }
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .background(isLoading ? Color.gray.gradient : Color.blue.gradient)
                        .clipShape(Capsule())
                        .shadow(color: .blue.opacity(0.3), radius: 10, y: 5)
                    }
                    .padding(.horizontal, 30)
                    .padding(.bottom, 20)
                    .disabled(isLoading)
                }
            }
            .navigationTitle("台北天氣預報")
        }
    }
    
    // 自定義卡片畫面
    @ViewBuilder
    func weatherCard(for item: WeatherItem) -> some View {
        HStack(spacing: 20) {
            Image(systemName: item.icon)
                .symbolRenderingMode(.multicolor)
                .font(.title)
                .frame(width: 50)
            
            VStack(alignment: .leading) {
                Text(item.date)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text("台北市")
                    .font(.caption2)
                    .foregroundColor(.blue)
            }
            
            Spacer()
            
            Text("\(item.temp, specifier: "%.1f")°")
                .font(.system(size: 28, weight: .bold, design: .rounded))
        }
        .padding()
        .background(.white.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }

    // MARK: - [Controller] 符合 RESTful 的 GET 請求
    func fetchWeather() async {
        withAnimation { isLoading = true }
        
        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=25.0478&longitude=121.5319&daily=temperature_2m_max&timezone=auto"
        guard let url = URL(string: urlString) else { return }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decodedData = try JSONDecoder().decode(WeatherData.self, from: data)
            
            let newItems = zip(decodedData.daily.time, decodedData.daily.temperature_2m_max).map {
                WeatherItem(date: $0, temp: $1)
            }
            
            withAnimation(.spring()) {
                self.weatherItems = newItems
            }
        } catch {
            print("讀取失敗: \(error)")
        }
        
        withAnimation { isLoading = false }
    }
}
