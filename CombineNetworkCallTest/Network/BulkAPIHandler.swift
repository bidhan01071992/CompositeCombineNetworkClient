import Foundation
import Combine

class BulkApiCallHandler {
    private let batchProcessor: BatchProcessor
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        guard let url = URL(string: "https://jsonplaceholder.typicode.com") else {
            fatalError("Invalid URL")
        }
        
        let requestBuilder = RequestBuilder(baseURL: url)
        let networkDispatcher = NetworkDispatcher(requestBuilder: requestBuilder)
        
        self.batchProcessor = BatchProcessor(
            networkDispatcher: networkDispatcher,
            maxConcurrentRequests: 5,    // Max 5 concurrent requests
            batchSize: 20,               // Process 20 requests per batch
            delayBetweenBatches: 0.2     // 200ms delay between batches
        )
    }
    
    func fetch1000Users() {
        // Create 1000 endpoints
        let endpoints: [GetUserEndpoint] = (1...1000).map { userId in
            GetUserEndpoint(userId: userId)
        }
        
        print("🚀 Starting to fetch \(endpoints.count) users...")
        
        batchProcessor.processBatchRequests(
            endpoints: endpoints,
            responseType: UserResponse.self,
            progressHandler: { completed, total in
                let percentage = Int((Double(completed) / Double(total)) * 100)
                print("📊 Progress: \(completed)/\(total) (\(percentage)%)")
            },
            completionHandler: { results in
                let successCount = results.compactMap { result in
                    if case .success = result { return result } else { return nil }
                }.count
                
                let failureCount = results.count - successCount
                
                print("✅ Completed: \(successCount) successful, \(failureCount) failed")
                
                // Process results on main queue for UI updates
                DispatchQueue.main.async {
                    self.handleResults(results)
                }
            }
        )
    }
    
    private func handleResults(_ results: [Result<UserResponse, APIError>]) {
        // Handle the results - update UI, save to database, etc.
        let users = results.compactMap { result -> UserResponse? in
            if case .success(let user) = result {
                return user
            }
            return nil
        }
        
        print("👥 Successfully fetched \(users.count) users")
        // Update UI or save to Core Data here
    }
}