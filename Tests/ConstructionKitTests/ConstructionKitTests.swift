import Testing
@testable import ConstructionKit

@Test("eight point star sequence builds expected steps")
func sequenceBuilds() throws {
    let result = try PatternLibrary.eightPointStar().build()

    #expect(result.steps.count == 7)
    #expect(result.title.contains("Eightfold"))
    #expect(result.entities.contains(where: { $0.id == "final.star-outline" }))
}

@Test("final step includes final pattern entities")
func finalStepEntities() throws {
    let result = try PatternLibrary.eightPointStar().build()
    let finalEntities = result.visibleEntities(at: result.steps.count, showsGuides: false)

    #expect(finalEntities.contains(where: { $0.id == "final.outer-octagon" }))
    #expect(finalEntities.contains(where: { $0.id == "final.inner-octagon" }))
    #expect(finalEntities.contains(where: { $0.id == "final.star-outline" }))
}

@Test("six point hexagram sequence builds expected steps")
func sixPointHexagramBuilds() throws {
    let result = try PatternLibrary.sixPointHexagram().build()

    #expect(result.steps.count == 7)
    #expect(result.title.contains("Hexagram"))
    #expect(result.entities.contains(where: { $0.id == "final.outer-hexagon" }))
    #expect(result.entities.contains(where: { $0.id == "final.ascending-triangle" }))
    #expect(result.entities.contains(where: { $0.id == "final.descending-triangle" }))
}

@Test("tenfold rosette sequence builds expected steps")
func tenfoldRosetteBuilds() throws {
    let result = try PatternLibrary.tenfoldRosette().build()

    #expect(result.steps.count == 6)
    #expect(result.title.contains("Tenfold"))
    #expect(result.entities.contains(where: { $0.id == "final.outer-decagon" }))
    #expect(result.entities.contains(where: { $0.id == "final.decagram" }))
    #expect(result.entities.contains(where: { $0.id == "final.inner-decagon" }))
}

@Test("built in constructions expose authored annotations")
func annotationsExist() throws {
    let result = try PatternLibrary.eightPointStar().build()

    #expect(result.visibleAnnotations(at: 1).contains(where: { $0.id == "annotation.governing-circle" }))
    #expect(result.visibleAnnotations(at: result.steps.count).contains(where: { $0.id == "annotation.final-rosette" }))
}
