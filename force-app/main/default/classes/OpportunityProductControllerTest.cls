@IsTest
private class OpportunityProductControllerTest {

    @TestSetup
    static void setup() {
        TestDataFactory.createOpportunityProductDataset();
    }

    @IsTest
    static void shouldReturnOpportunityProducts() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp With Lines' LIMIT 1];

        Test.startTest();
        List<OpportunityLineItem> lines = OpportunityProductController.getOpportunityProducts(opp.Id);
        Test.stopTest();

        Assert.areEqual(2, lines.size(), 'Both lines of the opportunity should be returned.');
        Assert.areEqual('Apple', lines[0].Product2.Name, 'Lines should be sorted by product name.');
        Assert.areEqual('Banana', lines[1].Product2.Name, 'Lines should be sorted by product name.');
    }

    @IsTest
    static void shouldReturnEmptyListWhenOpportunityHasNoLine() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp Without Lines' LIMIT 1];

        Test.startTest();
        List<OpportunityLineItem> lines = OpportunityProductController.getOpportunityProducts(opp.Id);
        Test.stopTest();

        Assert.isTrue(lines.isEmpty(), 'No line should be returned for an opportunity without product.');
    }

    @IsTest
    static void shouldThrowAuraHandledExceptionWhenUserHasNoAccess() {
        User restrictedUser = TestDataFactory.createRestrictedUser(true);
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp With Lines' LIMIT 1];

        Boolean exceptionThrown = false;
        System.runAs(restrictedUser) {
            try {
                OpportunityProductController.getOpportunityProducts(opp.Id);
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
        }

        Assert.isTrue(exceptionThrown, 'The query error should be converted into an AuraHandledException.');
    }
}
