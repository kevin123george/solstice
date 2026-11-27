import Foundation

struct WeatherSnapshot: Sendable, Equatable {
    let temperatureCelsius: Double
    let weatherCode: Int
    let isDay: Bool
    let cityName: String
    let fetchedAt: Date

    func formattedTemperature(useFahrenheit: Bool) -> String {
        let value = useFahrenheit ? (temperatureCelsius * 9.0 / 5.0 + 32.0) : temperatureCelsius
        return "\(Int(value.rounded()))°"
    }

    var sfSymbol: String {
        switch weatherCode {
        case 0:
            return isDay ? "sun.max" : "moon.stars"
        case 1, 2:
            return isDay ? "cloud.sun" : "cloud.moon"
        case 3:
            return "cloud"
        case 45, 48:
            return "cloud.fog"
        case 51, 53, 55, 56, 57:
            return "cloud.drizzle"
        case 61, 63, 65, 66, 67, 80, 81, 82:
            return "cloud.rain"
        case 71, 73, 75, 77, 85, 86:
            return "cloud.snow"
        case 95, 96, 99:
            return "cloud.bolt.rain"
        default:
            return isDay ? "cloud.sun" : "cloud.moon"
        }
    }

    var conditionLabel: String {
        switch weatherCode {
        case 0: return isDay ? "Clear Sky" : "Clear Night"
        case 1, 2: return "Partly Cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Mist & Fog"
        case 51, 53, 55, 56, 57: return "Light Drizzle"
        case 61, 63, 65, 66, 67, 80, 81, 82: return "Rain"
        case 71, 73, 75, 77, 85, 86: return "Snow"
        case 95, 96, 99: return "Thunderstorm"
        default: return "Ambient Sky"
        }
    }

    var suggestedAtmosphereID: AtmosphereID {
        switch weatherCode {
        case 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82, 95, 96, 99:
            return .kyotoRain
        case 71, 73, 75, 77, 85, 86:
            return .midnightCabin
        case 0, 1, 2:
            return isDay ? .alpineDawn : .orbitalDrift
        case 3, 45, 48:
            return temperatureCelsius <= 6.0 ? .midnightCabin : .nordicCoast
        default:
            return isDay ? .nordicCoast : .orbitalDrift
        }
    }
}

enum WeatherServiceError: LocalizedError {
    case cityNotFound(String)
    case locationUnavailable
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .cityNotFound(let city): return "Couldn't find “\(city)”"
        case .locationUnavailable: return "Auto-location unavailable"
        case .invalidResponse: return "Weather unavailable"
        }
    }
}

/// Zero-dependency keyless weather fetcher (Open-Meteo + optional GeoJS IP auto-location).
/// Only invoked when the user explicitly opts in to Live Weather in Studio Preferences.
enum WeatherService {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 12
        return URLSession(configuration: config)
    }()

    static func fetchWeather(cityOverride: String) async throws -> WeatherSnapshot {
        let trimmed = cityOverride.trimmingCharacters(in: .whitespacesAndNewlines)
        let coords: (lat: Double, lon: Double, city: String)

        if !trimmed.isEmpty {
            coords = try await geocodeCity(trimmed)
        } else {
            coords = try await autoDetectLocation()
        }

        let forecastURLString = "https://api.open-meteo.com/v1/forecast?latitude=\(coords.lat)&longitude=\(coords.lon)&current=temperature_2m,weather_code,is_day&timezone=auto"
        guard let url = URL(string: forecastURLString) else {
            throw WeatherServiceError.invalidResponse
        }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw WeatherServiceError.invalidResponse
        }

        let decoded = try JSONDecoder().decode(OpenMeteoForecastResponse.self, from: data)
        return WeatherSnapshot(
            temperatureCelsius: decoded.current.temperature_2m,
            weatherCode: decoded.current.weather_code,
            isDay: decoded.current.is_day == 1,
            cityName: coords.city,
            fetchedAt: Date()
        )
    }

    private static func geocodeCity(_ city: String) async throws -> (Double, Double, String) {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: city),
            URLQueryItem(name: "count", value: "1"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = components?.url else {
            throw WeatherServiceError.cityNotFound(city)
        }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw WeatherServiceError.invalidResponse
        }

        let decoded = try JSONDecoder().decode(OpenMeteoGeocodingResponse.self, from: data)
        guard let first = decoded.results?.first else {
            throw WeatherServiceError.cityNotFound(city)
        }
        return (first.latitude, first.longitude, first.name)
    }

    private static func autoDetectLocation() async throws -> (Double, Double, String) {
        guard let url = URL(string: "https://get.geojs.io/v1/ip/geo.json") else {
            throw WeatherServiceError.locationUnavailable
        }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw WeatherServiceError.locationUnavailable
        }

        let decoded = try JSONDecoder().decode(GeoJSResponse.self, from: data)
        guard let lat = Double(decoded.latitude), let lon = Double(decoded.longitude) else {
            throw WeatherServiceError.locationUnavailable
        }
        let city = (decoded.city?.isEmpty == false ? decoded.city : decoded.region) ?? "Local"
        return (lat, lon, city)
    }
}

private struct OpenMeteoGeocodingResponse: Decodable {
    struct Result: Decodable {
        let name: String
        let latitude: Double
        let longitude: Double
    }
    let results: [Result]?
}

private struct GeoJSResponse: Decodable {
    let latitude: String
    let longitude: String
    let city: String?
    let region: String?
}

private struct OpenMeteoForecastResponse: Decodable {
    struct Current: Decodable {
        let temperature_2m: Double
        let weather_code: Int
        let is_day: Int
    }
    let current: Current
}
