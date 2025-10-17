import Foundation

enum UnitStatus {
    case operational
    case maintenance
    case offline
}

class FarmUnit {
    var unitID: String
    var location: String
    var status: UnitStatus

    init(unitID: String, location: String, status: UnitStatus) {
        self.unitID = unitID
        self.location = location
        self.status = status
    }

    func reportStatus() -> String {
        return "Unit \(unitID) at \(location) is \(status)"
    }
}

class SoilSensor: FarmUnit {
    var moistureLevel: Double

    init(unitID: String, location: String, status: UnitStatus, moistureLevel: Double) {
        self.moistureLevel = moistureLevel
        super.init(unitID: unitID, location: location, status: status)
    }
}

class IrrigationController: FarmUnit {
    var isActive: Bool

    init(unitID: String, location: String, status: UnitStatus, isActive: Bool) {
        self.isActive = isActive
        super.init(unitID: unitID, location: location, status: status)
    }
}

class WeatherStation: FarmUnit {
    var temperature: Double
    var humidity: Double

    init(unitID: String, location: String, status: UnitStatus, temperature: Double, humidity: Double) {
        self.temperature = temperature
        self.humidity = humidity
        super.init(unitID: unitID, location: location, status: status)
    }
}

enum ScheduleError: Error {
    case unitOffline
}

protocol SchedulableUnit {
    func scheduleTask(at date: Date) throws
}

extension IrrigationController: SchedulableUnit {
    func scheduleTask(at date: Date) throws {
        if status == .offline {
            throw ScheduleError.unitOffline
        } else {
            print("Task scheduled for \(unitID) at \(date)")
        }
    }
}

extension SchedulableUnit {
    func isScheduled(using date: Date?) -> Bool {
        return date != nil
    }
}

struct UnitRegistry<T: FarmUnit> {
    var units: [T] = []

    subscript(index: Int) -> T? {
        return (index >= 0 && index < units.count) ? units[index] : nil
    }
}

enum DataError: Error {
    case collectionFailed
}

func collectData(units: [FarmUnit]) async throws -> [FarmUnit] {
    try await Task.sleep(nanoseconds: 500_000_000)
    if Bool.random() {
        throw DataError.collectionFailed
    }
    return units
}

func runSmartFarm() async {
    let soil = SoilSensor(unitID: "01", location: "Field A", status: .operational, moistureLevel: 45.0)
    let irrigation = IrrigationController(unitID: "02", location: "Field B", status: .operational, isActive: true)
    let weather = WeatherStation(unitID: "W1", location: "Field C", status: .maintenance, temperature: 30.0, humidity: 70.0)

    do {
        try irrigation.scheduleTask(at: Date())
    } catch {
        print("Scheduling failed: \(error)")
    }

    let scheduledDate: Date? = Date()
    print("Is irrigation scheduled? \(irrigation.isScheduled(using: scheduledDate))")

    var registry = UnitRegistry<FarmUnit>()
    registry.units = [soil, irrigation, weather]
    if let firstUnit = registry[0] {
        print("Accessed from registry: \(firstUnit.reportStatus())")
    }

    do {
        let collectedUnits = try await collectData(units: registry.units)
        print("Data collection successful!")
        let operationalUnits = collectedUnits.filter { $0.status == .operational }
        operationalUnits.forEach { print($0.reportStatus()) }
    } catch {
        print("Data collection failed: \(error)")
    }
}

import _Concurrency
Task {
    await runSmartFarm()
}

