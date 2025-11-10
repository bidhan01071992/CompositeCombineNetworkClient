//
//  ApiCallWithSucess.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import Foundation
import Combine

struct GetUserEndpoint: Endpoint {
    let userId: Int
    var path: String { "users/\(userId)" }
    var method: HTTPMethod { .get }
}

class ApiCallWithSucess {

    var cancellables = Set<AnyCancellable>()
    func callAPI() {
        guard let url = URL(string: "https://jsonplaceholder.typicode.com/") else {
            return
        }
        let dispatcher = NetworkDispatcher(requestBuilder: RequestBuilder(baseURL: url))

        dispatcher.request(GetUserEndpoint(userId: 1))
        .receive(on: DispatchQueue.main)
        .sink { completion in
            print("Completed: \(completion)")
        } receiveValue: { (user: UserResponse) in
            print("User Name:", user.name)
            print("User Email:", user.email)
        }.store(in: &cancellables)
    }
}

class UserResponse: Codable {
    let id: Int
    let name: String
    let email: String
}
