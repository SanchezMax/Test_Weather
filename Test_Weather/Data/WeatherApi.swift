//
//  WeatherApi.swift
//  Test_Weather
//
//  Created by Максим Зыкин on 02.04.2026.
//

import Foundation

enum WeatherError: Error {
    case noData
    case invalidUrl
}

class WeatherApi {
    private let apiKey = "fa8b3df74d4042b9aa7135114252304"
    private let baseUrl = "https://api.weatherapi.com/v1"
    
    private func request<T: Codable>(_ url: URL, type: T.Type, completion: @escaping (Result<T, Error>) -> Void) {
        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error {
                completion(.failure(error))
                return
            }
            
            guard let data else {
                completion(.failure(WeatherError.noData))
                return
            }
            
            do {
                let result = try JSONDecoder().decode(type, from: data)
                completion(.success(result))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
    
    func currentWeather(lat: Double, lon: Double, completion: @escaping (Result<WeatherResponse, Error>) -> Void) {
        let urlString = "\(baseUrl)/current.json?key=\(apiKey)&q=\(lat),\(lon)"
        
        guard let url = URL(string: urlString) else {
            completion(.failure(WeatherError.invalidUrl))
            return
        }
        
        request(url, type: WeatherResponse.self, completion: completion)
    }
    
    func forecast(lat: Double, lon: Double, completion: @escaping (Result<WeatherResponse, Error>) -> Void) {
        let urlString = "\(baseUrl)/forecast.json?key=\(apiKey)&q=\(lat),\(lon)&days=3"
        
        guard let url = URL(string: urlString) else {
            completion(.failure(WeatherError.invalidUrl))
            return
        }
        
        request(url, type: WeatherResponse.self, completion: completion)
    }
}
