//
//  ViewController.swift
//  Test_Weather
//
//  Created by Максим Зыкин on 01.04.2026.
//

import CoreLocation
import UIKit

class ViewController: UIViewController {
    private let locationManager = CLLocationManager()
    private let weatherApi = WeatherApi()
    
    private let stackView = UIStackView()
    private let cityLabel = UILabel()
    private let currentTempLabel = UILabel()
    private let conditionLabel = UILabel()
    private let todayRangeLabel = UILabel()
    private let loadingLabel = UILabel()
    private let errorLabel = UILabel()
    private let retryButton = UIButton(type: .system)
    private let hourlyStack = UIStackView()
    private let forecastStack = UIStackView()
    
    private let defaultLocation = (lat: 55.7539, lon: 37.6203)
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupLocation()
    }
    
    private func setupLocation() {
        locationManager.delegate = self
    }
    
    private func loadWeather(lat: Double, lon: Double) {
        locationManager.stopUpdatingLocation()
        
        cityLabel.text = nil
        currentTempLabel.text = nil
        conditionLabel.text = nil
        todayRangeLabel.text = nil
        hourlyStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        forecastStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        showLoading()
        
        let group = DispatchGroup()
        
        var currentResult: Result<WeatherResponse, Error>?
        var forecastResult: Result<WeatherResponse, Error>?
        
        group.enter()
        weatherApi.currentWeather(lat: lat, lon: lon) { result in
            currentResult = result
            group.leave()
        }
        
        group.enter()
        weatherApi.forecast(lat: lat, lon: lon) { result in
            forecastResult = result
            group.leave()
        }
        
        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            
            if let current = currentResult, let forecast = forecastResult {
                switch (current, forecast) {
                case(.success(let currentResp), .success(let forecastResp)):
                    self.showWeather(currentResp: currentResp, forecastResp: forecastResp)
                case (_, .failure(let error)):
                    self.showError(error.localizedDescription)
                case (.failure(let error), _):
                    self.showError(error.localizedDescription)
                }
            } else {
                self.showError("Unknown Error")
            }
        }
    }
    
    private func showLoading() {
        loadingLabel.text = "Loading..."
        loadingLabel.textColor = .gray
        loadingLabel.isHidden = false
        errorLabel.isHidden = true
        retryButton.isHidden = true
    }
    
    private func showError(_ message: String) {
        loadingLabel.isHidden = true
        errorLabel.text = "Error: \(message)"
        errorLabel.textColor = .systemRed
        errorLabel.isHidden = false
        retryButton.isHidden = false
    }
    
    private func showWeather(currentResp: WeatherResponse, forecastResp: WeatherResponse) {
        loadingLabel.isHidden = true
        errorLabel.isHidden = true
        retryButton.isHidden = true
        
        cityLabel.text = currentResp.location.name
        currentTempLabel.text = "\(Int(currentResp.current.tempC))°"
        conditionLabel.text = currentResp.current.condition.text
        
        if let forecast = forecastResp.forecast {
            let high = Int(forecast.forecastday[0].day.maxtempC)
            let low = Int(forecast.forecastday[0].day.mintempC)
            todayRangeLabel.text = "H:\(high)° L:\(low)°"
            
            showHourly(today: forecast.forecastday[0], tomorrow: forecast.forecastday[1])
            
            forecastStack.arrangedSubviews.forEach { $0.removeFromSuperview()}
            
            for i in 0..<min(3, forecast.forecastday.count) {
                let day = forecast.forecastday[i]
                
                let divider = makeDividerView()
                forecastStack.addArrangedSubview(divider)
                divider.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    divider.leadingAnchor.constraint(equalTo: forecastStack.leadingAnchor),
                    divider.trailingAnchor.constraint(equalTo: forecastStack.trailingAnchor),
                    divider.heightAnchor.constraint(equalToConstant: 1),
                ])
                
                let dayView = makeDayView(day: day, isCurrent: i == 0)
                forecastStack.addArrangedSubview(dayView)
            }
        }
    }
    
    private func showHourly(today: ForecastDay, tomorrow: ForecastDay) {
        let now = Date()
        let hours = today.hour.filter { Date(timeIntervalSince1970: TimeInterval($0.timeEpoch)) >= now } + tomorrow.hour
        
        hourlyStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for hour in hours {
            let hourView = makeHourView(hour: hour)
            hourView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            hourView.setContentHuggingPriority(.defaultLow, for: .horizontal)
            hourlyStack.addArrangedSubview(hourView)
        }
    }
    
    private func makeHourView(hour: Hour) -> UIView {
        let hourLabel = UILabel()
        let date = Date(timeIntervalSince1970: TimeInterval(hour.timeEpoch))
        let formatter = DateFormatter()
        formatter.dateFormat = "HH"
        hourLabel.text = formatter.string(from: date)
        hourLabel.font = .systemFont(ofSize: 12)
        hourLabel.textColor = .secondaryLabel
        
        let imageView = UIImageView()
        imageView.downloadedFrom(link: "https:\(hour.condition.icon)")
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.widthAnchor.constraint(equalToConstant: 40).isActive = true
        
        let tempLabel = UILabel()
        tempLabel.text = "\(Int(hour.tempC))°"
        tempLabel.font = .systemFont(ofSize: 14)
        tempLabel.textAlignment = .center
        
        let v = UIStackView(arrangedSubviews: [hourLabel, imageView, tempLabel])
        v.axis = .vertical
        v.spacing = 2
        v.alignment = .center
        v.distribution = .equalSpacing
        return v
    }
    
    private func makeDayView(day: ForecastDay, isCurrent: Bool) -> UIView {
        let dayLabel = UILabel()
        dayLabel.text = isCurrent ? "Today" : day.date
        dayLabel.font = .systemFont(ofSize: 18, weight: .regular)
        dayLabel.textAlignment = .left
        
        let imageView = UIImageView()
        imageView.downloadedFrom(link: "https:\(day.day.condition.icon)")
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.heightAnchor.constraint(equalToConstant: 40).isActive = true
        
        let tempLabel = UILabel()
        tempLabel.text = "\(Int(day.day.mintempC))°......\(Int(day.day.maxtempC))°"
        tempLabel.font = .systemFont(ofSize: 18, weight: .medium)
        tempLabel.textAlignment = .right
        
        let stack = UIStackView(arrangedSubviews: [dayLabel, imageView, tempLabel])
        stack.axis = .horizontal
        stack.spacing = 40
        stack.alignment = .center
        imageView.centerXAnchor.constraint(equalTo: stack.centerXAnchor, constant: 20).isActive = true
        
        return stack
    }
    
    private func makeDividerView() -> UIView {
        let divider = UIView()
        divider.backgroundColor = .separator
        divider.translatesAutoresizingMaskIntoConstraints = false
        return divider
    }
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        
        cityLabel.font = .systemFont(ofSize: 36, weight: .regular)
        currentTempLabel.text = "—°"
        currentTempLabel.font = .systemFont(ofSize: 108, weight: .thin)
        conditionLabel.text = "-"
        conditionLabel.font = .systemFont(ofSize: 20, weight: .regular)
        todayRangeLabel.text = "H:-° L:-°"
        todayRangeLabel.font = .systemFont(ofSize: 20, weight: .regular)
        
        loadingLabel.font = .systemFont(ofSize: 16, weight: .regular)
        loadingLabel.textAlignment = .center
        loadingLabel.isHidden = true
        
        errorLabel.font = .systemFont(ofSize: 16, weight: .regular)
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 3
        errorLabel.isHidden = true
        
        retryButton.setTitle("Retry", for: .normal)
        retryButton.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        retryButton.isHidden = true
        retryButton.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)
        
        let currentStack = UIStackView(arrangedSubviews: [cityLabel, currentTempLabel, conditionLabel, todayRangeLabel])
        currentStack.axis = .vertical
        currentStack.spacing = 0
        currentStack.alignment = .center
        currentStack.isLayoutMarginsRelativeArrangement = true
        currentStack.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 36, leading: 0, bottom: 36, trailing: 0)
        
        let hourlyTitle = UILabel()
        hourlyTitle.text = "Today / Tomorrow"
        hourlyTitle.font = .systemFont(ofSize: 14, weight: .regular)
        
        hourlyStack.axis = .horizontal
        hourlyStack.spacing = 8
        hourlyStack.alignment = .top
        hourlyStack.distribution = .fillEqually
        hourlyStack.translatesAutoresizingMaskIntoConstraints = false
        
        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.addSubview(hourlyStack)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hourlyStack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            hourlyStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            hourlyStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            hourlyStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            hourlyStack.heightAnchor.constraint(equalTo: scrollView.heightAnchor)
        ])
        
        let hourlyDivider = makeDividerView()
        
        let hourlyContainer = UIStackView(arrangedSubviews: [hourlyTitle, hourlyDivider, scrollView])
        hourlyContainer.axis = .vertical
        hourlyContainer.spacing = 16
        
        let hourlyBackground = UIView()
        hourlyBackground.backgroundColor = UIColor.systemGray6
        hourlyBackground.layer.cornerRadius = 16
        hourlyBackground.addSubview(hourlyContainer)
        hourlyContainer.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hourlyDivider.leadingAnchor.constraint(equalTo: hourlyContainer.leadingAnchor),
            hourlyDivider.trailingAnchor.constraint(equalTo: hourlyContainer.trailingAnchor),
            hourlyDivider.heightAnchor.constraint(equalToConstant: 1),
            hourlyContainer.topAnchor.constraint(equalTo: hourlyBackground.topAnchor, constant: 16),
            hourlyContainer.leadingAnchor.constraint(equalTo: hourlyBackground.leadingAnchor, constant: 16),
            hourlyContainer.trailingAnchor.constraint(equalTo: hourlyBackground.trailingAnchor, constant: -16),
            hourlyContainer.bottomAnchor.constraint(equalTo: hourlyBackground.bottomAnchor, constant: -16)
        ])
        
        forecastStack.axis = .vertical
        forecastStack.spacing = 8
        
        let forecastTitle = UILabel()
        forecastTitle.text = "3-DAY FORECAST"
        forecastTitle.font = .systemFont(ofSize: 14, weight: .medium)
        
        let forecastContainer = UIStackView(arrangedSubviews: [forecastTitle, forecastStack])
        forecastContainer.axis = .vertical
        forecastContainer.spacing = 8
        
        let forecastBackground = UIView()
        forecastBackground.backgroundColor = UIColor.systemGray6
        forecastBackground.layer.cornerRadius = 16
        forecastBackground.addSubview(forecastContainer)
        forecastContainer.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            forecastContainer.topAnchor.constraint(equalTo: forecastBackground.topAnchor, constant: 16),
            forecastContainer.leadingAnchor.constraint(equalTo: forecastBackground.leadingAnchor, constant: 16),
            forecastContainer.trailingAnchor.constraint(equalTo: forecastBackground.trailingAnchor, constant: -16),
            forecastContainer.bottomAnchor.constraint(equalTo: forecastBackground.bottomAnchor, constant: -16)
        ])
        
        stackView.axis = .vertical
        stackView.spacing = 16
        stackView.distribution = .fill
        stackView.alignment = .center
        
        stackView.addArrangedSubview(currentStack)
        stackView.addArrangedSubview(hourlyBackground)
        stackView.addArrangedSubview(forecastBackground)
        stackView.addArrangedSubview(loadingLabel)
        stackView.addArrangedSubview(errorLabel)
        stackView.addArrangedSubview(retryButton)
        
        view.addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hourlyBackground.widthAnchor.constraint(equalTo: stackView.widthAnchor),
            forecastBackground.widthAnchor.constraint(equalTo: stackView.widthAnchor),
            stackView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stackView.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            stackView.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }
    
    @objc private func retryTapped() {
        locationManager.startUpdatingLocation()
    }
}

extension ViewController: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            loadWeather(lat: defaultLocation.lat, lon: defaultLocation.lon)
            return
        }
        loadWeather(lat: location.coordinate.latitude, lon: location.coordinate.longitude)
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:  // Location services are available.
            manager.startUpdatingLocation()
            break
            
        case .restricted, .denied:  // Location services currently unavailable.
            loadWeather(lat: defaultLocation.lat, lon: defaultLocation.lon)
            break
            
        case .notDetermined:        // Authorization not determined yet.
            manager.requestWhenInUseAuthorization()
            break
            
        default:
            break
        }
    }
}
