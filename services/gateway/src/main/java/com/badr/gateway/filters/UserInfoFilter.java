package com.badr.gateway.filters;


import org.springframework.cloud.gateway.filter.GatewayFilterChain;
import org.springframework.cloud.gateway.filter.GlobalFilter;
import org.springframework.core.Ordered;
import org.springframework.http.server.reactive.ServerHttpRequest;
import org.springframework.security.core.context.ReactiveSecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ServerWebExchange;
import reactor.core.publisher.Mono;

import java.util.Base64;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Component
public class UserInfoFilter implements GlobalFilter, Ordered {

    @Override
    public Mono<Void> filter(ServerWebExchange exchange, GatewayFilterChain chain) {
        return ReactiveSecurityContextHolder.getContext()
                .filter(context -> context.getAuthentication() instanceof JwtAuthenticationToken)
                .map(context -> (JwtAuthenticationToken) context.getAuthentication())
                .flatMap(authentication -> {
                    Jwt jwt = authentication.getToken();

                    // Extraire les informations du token JWT
                    String userId = jwt.getSubject();
                    String username = jwt.getClaimAsString("preferred_username");
                    String email = jwt.getClaimAsString("email");
                    String firstName = jwt.getClaimAsString("given_name");
                    String lastName = jwt.getClaimAsString("family_name");

                    // Récupérer les rôles du realm
                    List<String> roles = extractRoles(jwt);

                    // Construire un objet JSON avec les informations
                    String userInfoJson = String.format(
                            "{\"userId\":\"%s\", \"username\":\"%s\", \"email\":\"%s\", \"firstName\":\"%s\", \"lastName\":\"%s\", \"roles\":[%s]}",
                            userId,
                            username != null ? username : "",
                            email != null ? email : "",
                            firstName != null ? firstName : "",
                            lastName != null ? lastName : "",
                            roles.stream().map(r -> "\"" + r + "\"").collect(Collectors.joining(","))
                    );

                    // Encoder en Base64 pour un transport sécurisé
                    String userInfoHeader = Base64.getEncoder().encodeToString(userInfoJson.getBytes());

                    // Ajouter les headers à la requête
                    ServerHttpRequest requestWithHeaders = exchange.getRequest().mutate()
                            .header("X-User-Info", userInfoHeader)
                            .header("X-User-Id", userId)
                            .build();

                    ServerWebExchange exchangeWithHeaders = exchange.mutate().request(requestWithHeaders).build();

                    return chain.filter(exchangeWithHeaders);
                })
                .switchIfEmpty(chain.filter(exchange));
    }

    private List<String> extractRoles(Jwt jwt) {
        try {
            // Extraire les rôles du realm
            Map<String, Object> realmAccess = jwt.getClaimAsMap("realm_access");
            if (realmAccess != null && realmAccess.containsKey("roles")) {
                return (List<String>) realmAccess.get("roles");
            }
        } catch (Exception e) {
            // Log l'erreur mais ne pas faire échouer la requête
        }
        return List.of();
    }

    @Override
    public int getOrder() {
        return -1; // Exécuter après l'authentification
    }
}
