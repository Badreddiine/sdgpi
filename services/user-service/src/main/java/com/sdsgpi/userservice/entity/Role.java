package com.sdsgpi.userservice.entity;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.CreationTimestamp;

import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.Set;

/**
 * Entité Role pour gérer les rôles métier
 * Complète les rôles Keycloak avec des informations métier spécifiques
 */
@Entity
@Table(name = "roles")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Role {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "name", nullable = false, unique = true)
    private String name; // Ex: ADMIN, USER, MANAGER, TECHNICIAN

    @Column(name = "display_name", nullable = false)
    private String displayName; // Ex: "Administrateur", "Utilisateur", "Gestionnaire"

    @Column(name = "description")
    private String description;

    @Column(name = "is_active")
    @Builder.Default
    private Boolean isActive = true;

    @OneToMany(mappedBy = "role", cascade = CascadeType.ALL, fetch = FetchType.LAZY)
    private Set<UserRole> userRoles;

    // --- CORRECTION APPLIQUÉE ICI ---
    @JsonIgnore
    @ManyToMany(fetch = FetchType.LAZY) // 1. Changer pour @ManyToMany
    @JoinTable(  // 2. Définir la table de jointure
            name = "role_permissions", // Le nom de votre table de jointure
            joinColumns = @JoinColumn(name = "role_id"), // Clé étrangère vers cette entité (Role)
            inverseJoinColumns = @JoinColumn(name = "permission_id") // Clé étrangère vers l'autre entité (Permission)
    )
    @Builder.Default // 3. Ajouter @Builder.Default pour que l'initialisation fonctionne avec Lombok
    private Set<Permission> rolePermissions = new HashSet<>();

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;
}
