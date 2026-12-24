/**
 * @description Search filter DTO for PropertySearchService.
 */
public class PropertySearchRequest {
    @AuraEnabled public String city;
    @AuraEnabled public String location;
    @AuraEnabled public String propertyType;
    @AuraEnabled public Integer bedrooms;
    @AuraEnabled public Decimal minPrice;
    @AuraEnabled public Decimal maxPrice;
    @AuraEnabled public List<String> amenities;
    @AuraEnabled public Boolean onlyAvailable;
    @AuraEnabled public Integer maxResults;

    public PropertySearchRequest() {
        this.onlyAvailable = true;
        this.maxResults = 50;
        this.amenities = new List<String>();
    }
}
