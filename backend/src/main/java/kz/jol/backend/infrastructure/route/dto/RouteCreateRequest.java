package kz.jol.backend.infrastructure.route.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record RouteCreateRequest(

        @NotBlank(message = "Route number is required")
        @Size(
            max = 20,
            message = "Route number must not exceed 20 characters"
        )
        String routeNumber,

        @NotBlank(message = "Route name is required")
        @Size(
            max = 255,
            message = "Route name must not exceed 255 characters"
        )
        String name,

        @Size(
            max = 2000,
            message = "Description must not exceed 2000 characters"
        )
        String description

) {
}