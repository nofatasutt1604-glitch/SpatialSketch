import Foundation
import simd

struct Vector3D: Codable, Equatable {
    var x: Float
    var y: Float
    var z: Float

    init(x: Float = 0, y: Float = 0, z: Float = 0) {
        self.x = x
        self.y = y
        self.z = z
    }

    init(_ value: SIMD3<Float>) {
        self.init(x: value.x, y: value.y, z: value.z)
    }

    var simdValue: SIMD3<Float> { SIMD3(x, y, z) }
}
