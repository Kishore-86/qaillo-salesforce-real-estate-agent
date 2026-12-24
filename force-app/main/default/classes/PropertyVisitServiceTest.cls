/**
 * @description Unit tests for PropertyVisitService: availability checks, scheduling,
 *              60-minute conflict detection, rescheduling, cancellation, and invalid transitions.
 */
@IsTest
private class PropertyVisitServiceTest {
    @IsTest
    static void testVisitLifecycleCheckScheduleRescheduleCancel() {
        Property__c prop = QailloTestDataFactory.buildProperty('Visit Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools', 'Available');
        insert prop;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Ananya', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');

        Datetime slot1 = System.now().addDays(2);
        Datetime slot2 = System.now().addDays(3);

        Test.startTest();
        PropertyVisitResult avail = PropertyVisitService.checkAvailability(prop.Id, slot1, UserInfo.getUserId());
        System.assertEquals(true, avail.isAvailable);

        PropertyVisitRequest schedReq = new PropertyVisitRequest();
        schedReq.buyerProfileId = bp.Id;
        schedReq.propertyId = prop.Id;
        schedReq.visitDateTime = slot1;
        schedReq.assignedRepId = UserInfo.getUserId();
        schedReq.notes = 'Morning visit';
        PropertyVisitResult schedRes = PropertyVisitService.scheduleVisit(schedReq);
        System.assertEquals(true, schedRes.isSuccess);
        System.assertEquals('Scheduled', schedRes.visitStatus);

        // Conflict check within 60-minute window
        PropertyVisitResult conflictAvail = PropertyVisitService.checkAvailability(prop.Id, slot1.addMinutes(30), UserInfo.getUserId());
        System.assertEquals(false, conflictAvail.isAvailable);
        System.assertEquals(2, conflictAvail.availableSlots.size());

        // Attempting to book conflicting slot throws QailloVisitException
        Boolean conflictThrew = false;
        try {
            PropertyVisitRequest conflictReq = new PropertyVisitRequest();
            conflictReq.buyerProfileId = bp.Id;
            conflictReq.propertyId = prop.Id;
            conflictReq.visitDateTime = slot1.addMinutes(15);
            PropertyVisitService.scheduleVisit(conflictReq);
        } catch (QailloVisitException e) {
            conflictThrew = true;
        }
        System.assertEquals(true, conflictThrew);

        // Reschedule
        PropertyVisitRequest reschedReq = new PropertyVisitRequest();
        reschedReq.visitId = schedRes.visitId;
        reschedReq.visitDateTime = slot2;
        PropertyVisitResult reschedRes = PropertyVisitService.rescheduleVisit(reschedReq);
        System.assertEquals('Rescheduled', reschedRes.visitStatus);

        // Cancel
        PropertyVisitRequest cancelReq = new PropertyVisitRequest();
        cancelReq.visitId = schedRes.visitId;
        cancelReq.cancellationReason = 'Buyer travelling';
        PropertyVisitResult cancelRes = PropertyVisitService.cancelVisit(cancelReq);
        System.assertEquals('Cancelled', cancelRes.visitStatus);
        Test.stopTest();

        // Attempting to reschedule a Cancelled visit must fail
        Boolean invalidTransitionThrew = false;
        try {
            PropertyVisitService.rescheduleVisit(reschedReq);
        } catch (QailloVisitException e) {
            invalidTransitionThrew = true;
        }
        System.assertEquals(true, invalidTransitionThrew);
    }

    @IsTest
    static void testUnavailablePropertyAndPastDateRejected() {
        Property__c soldProp = QailloTestDataFactory.buildProperty('Sold Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, null, 'Sold');
        insert soldProp;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Ananya', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, null);

        Test.startTest();
        PropertyVisitResult availSold = PropertyVisitService.checkAvailability(soldProp.Id, System.now().addDays(1), null);
        System.assertEquals(false, availSold.isAvailable);

        PropertyVisitResult availPast = PropertyVisitService.checkAvailability(soldProp.Id, System.now().addDays(-1), null);
        System.assertEquals(false, availPast.isAvailable);

        Boolean threwSold = false;
        try {
            PropertyVisitRequest req = new PropertyVisitRequest();
            req.buyerProfileId = bp.Id;
            req.propertyId = soldProp.Id;
            req.visitDateTime = System.now().addDays(1);
            PropertyVisitService.scheduleVisit(req);
        } catch (QailloVisitException e) {
            threwSold = true;
        }
        System.assertEquals(true, threwSold);
        Test.stopTest();
    }
}
