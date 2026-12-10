import Foundation

struct RideRequest: Identifiable {
    let id = UUID()
    let classId: UUID
    let includesMidnight: Bool
    let resume: RideSnapshot?

    init(classId: UUID, includesMidnight: Bool, resume: RideSnapshot? = nil) {
        self.classId = classId
        self.includesMidnight = includesMidnight
        self.resume = resume
    }
}
