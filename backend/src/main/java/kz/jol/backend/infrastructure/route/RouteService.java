package kz.jol.backend.infrastructure.route;

import kz.jol.backend.common.exception.DuplicateResourceException;
import kz.jol.backend.common.exception.ResourceNotFoundException;

import kz.jol.backend.infrastructure.route.dto.RouteCreateRequest;
import kz.jol.backend.infrastructure.route.dto.RouteUpdateRequest;
import kz.jol.backend.infrastructure.route.dto.RouteStatusRequest;
import kz.jol.backend.infrastructure.route.dto.RouteResponse;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Transactional(readOnly = true)
public class RouteService {

    private final RouteRepository routeRepository;

    public RouteService(RouteRepository routeRepository) {
        this.routeRepository = routeRepository;
    }

    public List<RouteResponse> getAllRoutes() {

        return routeRepository.findAll()
                .stream()
                .map(RouteMapper::toResponse)
                .toList();
    }

    public RouteResponse getRouteById(Long id) {

        return RouteMapper.toResponse(findRoute(id));
    }

    public RouteResponse getRouteByNumber(String routeNumber) {

        Route route = routeRepository
                .findByRouteNumber(routeNumber.trim())
                .orElseThrow(() ->
                        new ResourceNotFoundException(
                                "Route not found: " + routeNumber
                        )
                );

        return RouteMapper.toResponse(route);
    }

    public List<RouteResponse> getActiveRoutes() {

        return routeRepository.findAllByActiveTrue()
                .stream()
                .map(RouteMapper::toResponse)
                .toList();
    }

    public List<RouteResponse> getInactiveRoutes() {

        return routeRepository.findAllByActiveFalse()
                .stream()
                .map(RouteMapper::toResponse)
                .toList();
    }

    public List<RouteResponse> searchRoutes(String name) {

        return routeRepository
                .findByNameContainingIgnoreCase(name.trim())
                .stream()
                .map(RouteMapper::toResponse)
                .toList();
    }

    @Transactional
    public RouteResponse createRoute(
            RouteCreateRequest request
    ) {
        String routeNumber = request.routeNumber().trim();

        if (routeRepository.existsByRouteNumber(routeNumber)) {

            throw new DuplicateResourceException(
                    "Route number already exists: " + routeNumber
            );
        }

        Route route = new Route(
                routeNumber,
                request.name().trim(),
                normalizeDescription(request.description())
        );

        Route savedRoute = routeRepository.saveAndFlush(route);

        return RouteMapper.toResponse(savedRoute);
    }

    @Transactional
    public RouteResponse updateRoute(
            Long id,
            RouteUpdateRequest request
    ) {
        Route route = findRoute(id);

        String routeNumber = request.routeNumber().trim();

        if (routeRepository.existsByRouteNumberAndIdNot(
                routeNumber,
                id
        )) {
            throw new DuplicateResourceException(
                    "Route number already exists: " + routeNumber
            );
        }

        route.setRouteNumber(routeNumber);
        route.setName(request.name().trim());
        route.setDescription(
                normalizeDescription(request.description())
        );

        routeRepository.flush();

        return RouteMapper.toResponse(route);
    }

    @Transactional
    public RouteResponse updateRouteStatus(
            Long id,
            RouteStatusRequest request
    ) {
        Route route = findRoute(id);

        route.setActive(request.active());

        routeRepository.flush();

        return RouteMapper.toResponse(route);
    }

    private Route findRoute(Long id) {

        return routeRepository.findById(id)
                .orElseThrow(() ->
                        new ResourceNotFoundException(
                                "Route not found with ID: " + id
                        )
                );
    }

    private String normalizeDescription(String description) {

        if (description == null || description.isBlank()) {
            return null;
        }

        return description.trim();
    }
}