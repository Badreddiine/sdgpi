package com.badr.gateway;

import org.junit.jupiter.api.Disabled;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;

@Disabled("Temporarily disabled due to Keycloak configuration issues in test context")
@SpringBootTest
@ActiveProfiles("test")
class GatewayApplicationTests {

	@Test
	@Disabled("Temporarily disabled due to Keycloak configuration issues in test context")
	void contextLoads() {
	}
}

