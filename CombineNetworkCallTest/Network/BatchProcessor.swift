import Foundation
import Combine

class BatchProcessor {
    private let networkDispatcher: NetworkDispatcher
    private let maxConcurrentRequests: Int
    private let batchSize: Int
    private let delayBetweenBatches: TimeInterval
    private var cancellables = Set<AnyCancellable>()
    
    //maxConcurrentRequests - Maximum simultaneous requests
    //batchSize - Requests per group
    init(networkDispatcher: NetworkDispatcher, 
         maxConcurrentRequests: Int = 5,
         batchSize: Int = 10,
         delayBetweenBatches: TimeInterval = 0.1) {
        self.networkDispatcher = networkDispatcher
        self.maxConcurrentRequests = maxConcurrentRequests
        self.batchSize = batchSize
        self.delayBetweenBatches = delayBetweenBatches
    }
    
    //endpoints - 1000 endpoints
    //progressHandler- check the progress
    //completionHandler -  once completed
    func processBatchRequests<T: Decodable & AnyObject>(
        endpoints: [Endpoint],
        responseType: T.Type,
        progressHandler: @escaping (Int, Int) -> Void = { _, _ in },
        completionHandler: @escaping ([Result<T, APIError>]) -> Void
    ) {
        // Results from API calls from all batches
        var results: [Result<T, APIError>] = []
        // count of completed requests
        var completedCount = 0
        let totalCount = endpoints.count
        
        // Split into batches
        let batches = endpoints.chunked(into: batchSize)

        // Creates a publisher that emits each batch sequentially
        // Example: 100 endpoints with batchSize = 10 → 10 batches of 10 endpoints each
        // enumerated() adds index numbers: (0, batch1), (1, batch2), (2, batch3)...
        Publishers.Sequence(sequence: batches.enumerated())
        // Only processes 1 batch at a time
            .flatMap(maxPublishers: .max(1)) { [weak self] (batchIndex, batch) -> AnyPublisher<[Result<T, APIError>], Never> in
                guard let self = self else {
                    return Just([]).eraseToAnyPublisher()
                }
                
                // Add delay between batches (except first)
                let delayPublisher = batchIndex == 0 
                    ? Just(()).eraseToAnyPublisher()
                    : Just(()).delay(for: .seconds(self.delayBetweenBatches), scheduler: DispatchQueue.global()).eraseToAnyPublisher()
                
                // waits for delay publisher
                // processBatch - Handle the actual network requests for this batch
                return delayPublisher
                    .flatMap { _ in
                        self.processBatch(batch, responseType: responseType)
                    }
                    .eraseToAnyPublisher()
            }
            .sink(
                receiveCompletion: { completion in
                    print("✅ All batches completed")
                    completionHandler(results)
                },
                // once each batch is completed
                // batchResults -  Array of results from the batch
                receiveValue: { batchResults in
                    results.append(contentsOf: batchResults)
                    completedCount += batchResults.count
                    progressHandler(completedCount, totalCount)
                }
            )
            .store(in: &cancellables)
    }
    
    private func processBatch<T: Decodable & AnyObject>(
        _ endpoints: [Endpoint],
        responseType: T.Type
    ) -> AnyPublisher<[Result<T, APIError>], Never> {
        
        // Execute one batch
        let publishers = endpoints.map { endpoint in
            networkDispatcher.request(endpoint)
                .map { response in Result<T, APIError>.success(response) }
                .catch { error in Just(Result<T, APIError>.failure(error)) }
                .eraseToAnyPublisher()
        }
        
        // Run all the requests simultaneously
        // collect - wait for all requests to complete
        // returns an array of results once the entire batch is done.
        return Publishers.MergeMany(publishers)
            .collect()
            .eraseToAnyPublisher()
    }
}

// Helper extension for chunking arrays
// stride(from: 0, to: count, by: size): Creates indices like [0, 10, 20, 30...]
// For each starting index, creates a subarray of size elements
// Swift.min($0 + size, count): Handles the last chunk that might be smaller
// Example: [1,2,3,4,5,6,7].chunked(into: 3) → [[1,2,3], [4,5,6], [7]]
extension Array {
    func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}