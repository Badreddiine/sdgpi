package com.badr.gateway.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.convert.converter.Converter;
import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.config.annotation.web.reactive.EnableWebFluxSecurity;
import org.springframework.security.config.web.server.ServerHttpSecurity;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.oauth2.server.resource.authentication.ReactiveJwtAuthenticationConverterAdapter;
import org.springframework.security.web.server.SecurityWebFilterChain;
import org.springframework.security.web.server.ServerAuthenticationEntryPoint;
import org.springframework.http.HttpStatus;
import reactor.core.publisher.Mono;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import java.util.stream.Stream;

@Configuration
@EnableWebFluxSecurity
public class SecurityConfig {

    @Bean
    public SecurityWebFilterChain springSecurityFilterChain(ServerHttpSecurity http) {
        return http
                .csrf(ServerHttpSecurity.CsrfSpec::disable)
                .authorizeExchange(exchanges -> exchanges
                        // ENDPOINTS PUBLICS - SWAGGER ET DOCUMENTATION
                        .pathMatchers(
                                "/swagger-ui.html",
                                "/swagger-ui/**",
                                "/v3/api-docs/**",
                                "/webjars/**",
                                "/swagger-resources/**",
                                "/swagger-config/**",
                                "/equipment/swagger-ui/**",
                                "/equipment/v3/api-docs/**",
                                "/equipment/swagger-ui.html",
                                "/*/swagger-ui/**",
                                "/*/v3/api-docs/**",
                                "/*/swagger-ui.html"
                        ).permitAll()

                        // ENDPOINTS ACTUATOR ET MONITORING
                        .pathMatchers(
                                "/actuator/**",
                                "/equipment/actuator/**",
                                "/*/actuator/**"
                        ).permitAll()

                        // ENDPOINTS EUREKA ET INFRASTRUCTURE
                        .pathMatchers(
                                "/eureka/**",
                                "/",
                                "/health/**",
                                "/info/**",
                                "/favicon.ico"
                        ).permitAll()

                        // ENDPOINTS PUBLICS D'AUTHENTIFICATION
                        .pathMatchers(
                                "/api/auth/**",
                                "/api/public/**",
                                "/realms/**",
                                "/login/**",
                                "/register/**"
                        ).permitAll()

                        // ENDPOINTS PROTÉGÉS - GESTION DES UTILISATEURS
                        .pathMatchers("/api/users/all").hasRole("ADMIN")
                        .pathMatchers("/api/users/me/**").hasAnyRole("USER", "ADMIN", "INGENIEUR", "TECHNICIEN", "OPERATEUR")
                        .pathMatchers("/api/projects/**").hasAnyRole("ADMIN", "INGENIEUR", "TECHNICIEN")

                        // EQUIPMENT SERVICE ENDPOINTS - PROTÉGÉS
                        .pathMatchers("/api/equipments/**").hasAnyRole("ADMIN", "INGENIEUR", "TECHNICIEN", "OPERATEUR")
                        .pathMatchers("/api/alertes/**").hasAnyRole("ADMIN", "INGENIEUR", "TECHNICIEN", "OPERATEUR")
                        .pathMatchers("/api/donnees-capteur/**").hasAnyRole("ADMIN", "INGENIEUR", "TECHNICIEN", "OPERATEUR")
                        .pathMatchers("/api/regles-seuil/**").hasAnyRole("ADMIN", "INGENIEUR", "TECHNICIEN")

                        // PAR DÉFAUT - AUTHENTIFICATION REQUISE
                        .anyExchange().authenticated()
                )
                .oauth2ResourceServer(oauth2 -> oauth2
                        .jwt(jwt -> jwt
                                .jwtAuthenticationConverter(grantedAuthoritiesConverter())
                        )
                        .authenticationEntryPoint(customAuthenticationEntryPoint())
                )

                .build();
    }

    @Bean
    public ServerAuthenticationEntryPoint customAuthenticationEntryPoint() {
        return (exchange, ex) -> {
            String path = exchange.getRequest().getPath().value();

            // Patterns d'endpoints publics
            String[] publicPatterns = {
                    "/actuator", "/swagger-ui", "/v3/api-docs", "/webjars",
                    "/equipment/swagger-ui", "/equipment/v3/api-docs",
                    "/eureka", "/health", "/info", "/swagger-resources",
                    "/favicon.ico", "/swagger-config"
            };

            // Vérifier si c'est un endpoint public
            for (String pattern : publicPatterns) {
                if (path.contains(pattern)) {
                    return Mono.empty();
                }
            }

            // Définir le statut 401 pour les endpoints protégés
            exchange.getResponse().setStatusCode(HttpStatus.UNAUTHORIZED);
            return exchange.getResponse().setComplete();
        };
    }

    private Converter<Jwt, Mono<AbstractAuthenticationToken>> grantedAuthoritiesConverter() {
        JwtAuthenticationConverter jwtAuthenticationConverter = new JwtAuthenticationConverter();
        jwtAuthenticationConverter.setJwtGrantedAuthoritiesConverter(new KeycloakRealmRoleConverter());
        return new ReactiveJwtAuthenticationConverterAdapter(jwtAuthenticationConverter);
    }

    static class KeycloakRealmRoleConverter implements Converter<Jwt, Collection<GrantedAuthority>> {

        @Override
        public Collection<GrantedAuthority> convert(Jwt jwt) {
            try {
                final Map<String, Object> realmAccess = jwt.getClaimAsMap("realm_access");
                final Map<String, Object> resourceAccess = jwt.getClaimAsMap("resource_access");

                Stream<String> realmRoles = Stream.empty();
                if (realmAccess != null && realmAccess.containsKey("roles")) {
                    realmRoles = ((List<String>) realmAccess.get("roles")).stream();
                }

                Stream<String> clientRoles = Stream.empty();
                if (resourceAccess != null && resourceAccess.containsKey("frontend-client")) {
                    final Map<String, Object> clientResource = (Map<String, Object>) resourceAccess.get("frontend-client");
                    if (clientResource != null && clientResource.containsKey("roles")) {
                        clientRoles = ((List<String>) clientResource.get("roles")).stream();
                    }
                }

                return Stream.concat(realmRoles, clientRoles)
                        .map(role -> new SimpleGrantedAuthority("ROLE_" + role.toUpperCase()))
                        .collect(Collectors.toList());

            } catch (Exception e) {
                System.err.println("Erreur lors de l'extraction des rôles JWT: " + e.getMessage());
                return List.of();
            }
        }
    }
}

