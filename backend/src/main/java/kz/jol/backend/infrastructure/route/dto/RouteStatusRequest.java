package kz.jol.backend.infrastructure.route.dto;

import jakarta.validation.constraints.NotNull;

public record RouteStatusRequest(

        @NotNull(message = "Active status is required")
        Boolean active

) {
}