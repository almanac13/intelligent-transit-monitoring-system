package kz.jol.backend.infrastructure.route;

import jakarta.validation.Valid;

import kz.jol.backend.infrastructure.route.dto.RouteCreateRequest;
import kz.jol.backend.infrastructure.route.dto.RouteUpdateRequest;
import kz.jol.backend.infrastructure.route.dto.RouteStatusRequest;
import kz.jol.backend.infrastructure.route.dto.RouteResponse;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.net.URI;
import java.util.List;

@RestController
@RequestMapping("/api/v1/routes")
public class RouteController {

    private final RouteService routeService;

    public RouteController(RouteService routeService) {
        this.routeService = routeService;
    }

    @GetMapping
    public ResponseEntity<List<RouteResponse>> getAllRoutes() {

        return ResponseEntity.ok(
                routeService.getAllRoutes()
        );
    }

    @GetMapping("/{id}")
    public ResponseEntity<RouteResponse> getRouteById(
            @PathVariable Long id
    ) {
        return ResponseEntity.ok(
                routeService.getRouteById(id)
        );
    }

    @GetMapping("/number/{routeNumber}")
    public ResponseEntity<RouteResponse> getRouteByNumber(
            @PathVariable String routeNumber
    ) {
        return ResponseEntity.ok(
                routeService.getRouteByNumber(routeNumber)
        );
    }

    @GetMapping("/active")
    public ResponseEntity<List<RouteResponse>> getActiveRoutes() {

        return ResponseEntity.ok(
                routeService.getActiveRoutes()
        );
    }

    @GetMapping("/inactive")
    public ResponseEntity<List<RouteResponse>> getInactiveRoutes() {

        return ResponseEntity.ok(
                routeService.getInactiveRoutes()
        );
    }

    @GetMapping("/search")
    public ResponseEntity<List<RouteResponse>> searchRoutes(
            @RequestParam String name
    ) {
        return ResponseEntity.ok(
                routeService.searchRoutes(name)
        );
    }

    @PostMapping
    public ResponseEntity<RouteResponse> createRoute(
            @Valid @RequestBody RouteCreateRequest request
    ) {
        RouteResponse response = routeService.createRoute(request);

        URI location = URI.create(
                "/api/v1/routes/" + response.id()
        );

        return ResponseEntity
                .created(location)
                .body(response);
    }

    @PutMapping("/{id}")
    public ResponseEntity<RouteResponse> updateRoute(
            @PathVariable Long id,
            @Valid @RequestBody RouteUpdateRequest request
    ) {
        return ResponseEntity.ok(
                routeService.updateRoute(id, request)
        );
    }

    @PatchMapping("/{id}/status")
    public ResponseEntity<RouteResponse> updateRouteStatus(
            @PathVariable Long id,
            @Valid @RequestBody RouteStatusRequest request
    ) {
        return ResponseEntity.ok(
                routeService.updateRouteStatus(id, request)
        );
    }
}