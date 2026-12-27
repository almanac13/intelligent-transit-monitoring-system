package kz.jol.backend.infrastructure.route;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface RouteRepository
        extends JpaRepository<Route, Long> {

    Optional<Route> findByRouteNumber(String routeNumber);

    boolean existsByRouteNumber(String routeNumber);

    boolean existsByRouteNumberAndIdNot(
            String routeNumber,
            Long id
    );

    List<Route> findAllByActiveTrue();

    List<Route> findAllByActiveFalse();

    List<Route> findByNameContainingIgnoreCase(String name);
}