package kz.jol.backend.infrastructure.route;

import kz.jol.backend.infrastructure.route.dto.RouteResponse;

public final class RouteMapper {

    private RouteMapper() {
    }

    public static RouteResponse toResponse(Route route) {

        return new RouteResponse(
                route.getId(),
                route.getRouteNumber(),
                route.getName(),
                route.getDescription(),
                route.isActive(),
                route.getCreatedAt(),
                route.getUpdatedAt()
        );
    }
}