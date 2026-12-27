package kz.jol.backend.infrastructure.route.dto;

import java.time.LocalDateTime;

public record RouteResponse(

        Long id,

        String routeNumber,

        String name,

        String description,

        boolean active,

        LocalDateTime createdAt,

        LocalDateTime updatedAt

) {
}