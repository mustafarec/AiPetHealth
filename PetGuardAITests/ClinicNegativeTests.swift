import XCTest
@testable import PetGuardAI

@MainActor
final class ClinicNegativeTests: XCTestCase {

    func testFetchNearbyClinics_failure_setsErrorAndResetsLoading() async {
        let failingService = FailingClinicService(mode: .searchFails(APIError.serviceUnavailable))
        let viewModel = CareViewModel(clinicService: failingService)
        viewModel.isLoading = true

        let expectation = XCTestExpectation(description: "Clinic fetch completes")
        viewModel.fetchNearbyClinics()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            XCTAssertFalse(viewModel.isLoading, "isLoading must be reset on failure")
            XCTAssertNotNil(viewModel.errorMessage, "errorMessage must be set on failure")
            XCTAssertTrue(viewModel.clinics.isEmpty, "clinics must be empty on failure")
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 2.0)
    }

    func testFetchNearbyClinics_emptyResults_showsEmptyList() async {
        let emptyService = FailingClinicService(mode: .emptyResults)
        let viewModel = CareViewModel(clinicService: emptyService)

        let expectation = XCTestExpectation(description: "Clinic fetch completes")
        viewModel.fetchNearbyClinics()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            XCTAssertFalse(viewModel.isLoading)
            XCTAssertTrue(viewModel.clinics.isEmpty)
            XCTAssertNil(viewModel.errorMessage, "empty results should not set error")
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 2.0)
    }

    func testFetchNearbyClinics_networkError_hasDescriptiveMessage() async {
        let failingService = FailingClinicService(mode: .searchFails(APIError.networkError(underlying: URLError(.notConnectedToInternet))))
        let viewModel = CareViewModel(clinicService: failingService)

        let expectation = XCTestExpectation(description: "Clinic fetch completes")
        viewModel.fetchNearbyClinics()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            XCTAssertNotNil(viewModel.errorMessage)
            XCTAssertFalse(viewModel.errorMessage?.isEmpty ?? true)
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 2.0)
    }

    func testRetryAfterError_clearsPreviousError() async {
        let failingService = FailingClinicService(mode: .searchFails(APIError.serviceUnavailable))
        let viewModel = CareViewModel(clinicService: failingService)

        let expectation1 = XCTestExpectation(description: "First fetch fails")
        viewModel.fetchNearbyClinics()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            XCTAssertNotNil(viewModel.errorMessage)
            expectation1.fulfill()
        }
        await fulfillment(of: [expectation1], timeout: 2.0)

        viewModel.errorMessage = nil
        let expectation2 = XCTestExpectation(description: "Second fetch")
        viewModel.fetchNearbyClinics()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            XCTAssertNotNil(viewModel.errorMessage, "error should be set again on retry failure")
            expectation2.fulfill()
        }
        await fulfillment(of: [expectation2], timeout: 2.0)
    }

    func testFetchClinics_success_clearsPreviousError() async {
        let mockService = MockClinicService()
        let viewModel = CareViewModel(clinicService: mockService)
        viewModel.errorMessage = "Old error"

        let expectation = XCTestExpectation(description: "Clinic fetch completes")
        viewModel.fetchNearbyClinics()

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            XCTAssertNil(viewModel.errorMessage, "error should be cleared on success")
            XCTAssertFalse(viewModel.clinics.isEmpty)
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 3.0)
    }

    func testCallClinic_withInvalidPhone_handlesGracefully() {
        let viewModel = CareViewModel(clinicService: MockClinicService())
        let clinic = VeterinaryClinic(
            id: UUID(),
            name: "Test",
            address: "Address",
            phoneNumber: "invalid phone with spaces !!!",
            latitude: 37.7,
            longitude: -122.4,
            rating: 4.0,
            distanceInKm: 1.0
        )
        viewModel.callClinic(clinic)
    }
}
