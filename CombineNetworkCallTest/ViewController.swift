//
//  ViewController.swift
//  CombineNetworkCallTest
//
//  Created by Bidhan on 05/11/25.
//

import UIKit

class ViewController: UIViewController {

    let success = ApiCallWithSucess()
    let bulkApiHandler = BulkApiCallHandler()
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        success.callAPI()
        bulkApiHandler.fetch1000Users()
    }


}

/*

📱 Main Thread (UI)
│
├── viewDidLoad()
├── fetch1000Users()
├── processBatchRequests()
├── Publishers.Sequence() setup
│
🔄 THREAD SWITCH via .subscribe(on: backgroundQueue)
│
📡 Background Thread (network.background)
│
├── URLSession.dataTaskPublisher
├── Network requests execution
├── JSON decoding
├── Combine pipeline processing
├── Batch completion handling
│
🔄 THREAD SWITCH BACK via DispatchQueue.main.async
│
📱 Main Thread (UI)
│
├── completionHandler callback
├── handleResults()
├── UI updates

*/

