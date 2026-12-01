public with sharing class OpportunityProductSelector {
    public static List<OpportunityLineItem> getOpportunityProductByOpportunityId(Id opportunityId) {
        return [
            SELECT Id, Product2Id, Product2.Name, UnitPrice, TotalPrice, Quantity, Product2.QuantityInStock__c 
            FROM OpportunityLineItem 
            WHERE OpportunityId= :opportunityId 
            WITH USER_MODE 
            ORDER by Product2.Name ASC

        ];
    }
}