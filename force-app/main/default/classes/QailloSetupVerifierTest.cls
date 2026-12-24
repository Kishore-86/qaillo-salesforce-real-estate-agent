/**
 * @description Unit test for QailloSetupVerifier confirming Apex test execution in qaillo-dev.
 */
@IsTest
private class QailloSetupVerifierTest {
    @IsTest
    static void testGetVerificationStatus() {
        Test.startTest();
        String status = QailloSetupVerifier.getVerificationStatus();
        Test.stopTest();

        System.assertEquals(
            'Qaillo DX environment verified',
            status,
            'Expected verification status message to match.'
        );
    }
}
