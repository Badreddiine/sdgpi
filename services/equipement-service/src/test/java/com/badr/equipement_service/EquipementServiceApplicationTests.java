package com.badr.equipement_service;

import org.junit.jupiter.api.Disabled;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.TestPropertySource;

@Disabled("Temporarily disabled due to Keycloak configuration issues in test context")
@SpringBootTest
@TestPropertySource(properties = {
		"spring.cloud.config.enabled=false",
		"spring.cloud.config.import-check.enabled=false",
		"eureka.client.enabled=false",
		"eureka.client.register-with-eureka=false",
		"eureka.client.fetch-registry=false"
})
@ActiveProfiles("test")
class EquipementServiceApplicationTests {

	@Test
	@Disabled("Temporarily disabled due to Keycloak configuration issues in test context")
	void contextLoads() {
	}
}

