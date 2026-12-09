@IsTest
private class OpportunityProductSelectorTest {

    @TestSetup
    static void setup() {
        TestDataFactory.createOpportunityProductDataset();
    }

    @IsTest
    static void shouldReturnLinesSortedByProductName() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp With Lines' LIMIT 1];

        Test.startTest();
        List<OpportunityLineItem> lines = OpportunityProductSelector.getOpportunityProductByOpportunityId(opp.Id);
        Test.stopTest();

        Assert.areEqual(2, lines.size(), 'Both lines of the opportunity should be returned.');
        Assert.areEqual('Apple', lines[0].Product2.Name, 'Lines should be sorted by product name (first).');
        Assert.areEqual('Banana', lines[1].Product2.Name, 'Lines should be sorted by product name (second).');
    }

    @IsTest
    static void shouldReturnExpectedFields() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp With Lines' LIMIT 1];

        Test.startTest();
        List<OpportunityLineItem> lines = OpportunityProductSelector.getOpportunityProductByOpportunityId(opp.Id);
        Test.stopTest();

        OpportunityLineItem apple = lines[0];
        Assert.areEqual(2, apple.Quantity, 'Quantity should be returned.');
        Assert.areEqual(3, apple.UnitPrice, 'UnitPrice should be returned.');
        Assert.areEqual(6, apple.TotalPrice, 'TotalPrice should be returned.');
        Assert.areEqual(5, apple.Product2.QuantityInStock__c, 'Stock quantity should be returned.');
        Assert.isNotNull(apple.Product2Id, 'Product2Id should be returned.');
    }

    @IsTest
    static void shouldReturnEmptyListWhenOpportunityHasNoLine() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp Without Lines' LIMIT 1];

        Test.startTest();
        List<OpportunityLineItem> lines = OpportunityProductSelector.getOpportunityProductByOpportunityId(opp.Id);
        Test.stopTest();

        Assert.isTrue(lines.isEmpty(), 'No line should be returned for an opportunity without product.');
    }

    @IsTest
    static void shouldReturnEmptyListWhenOpportunityIdIsNull() {
        Test.startTest();
        List<OpportunityLineItem> lines = OpportunityProductSelector.getOpportunityProductByOpportunityId(null);
        Test.stopTest();

        Assert.isTrue(lines.isEmpty(), 'A null Id should return an empty list.');
    }

    @IsTest
    static void shouldEnforceUserModeSecurity() {
        User restrictedUser = TestDataFactory.createRestrictedUser(true);
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Opp With Lines' LIMIT 1];

        Boolean exceptionThrown = false;
        System.runAs(restrictedUser) {
            try {
                OpportunityProductSelector.getOpportunityProductByOpportunityId(opp.Id);
            } catch (QueryException e) {
                exceptionThrown = true;
            }
        }

        Assert.isTrue(exceptionThrown, 'A user without access should get a QueryException (WITH USER_MODE).');
    }
}
