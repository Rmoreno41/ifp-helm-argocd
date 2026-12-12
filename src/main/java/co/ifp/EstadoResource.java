package co.ifp;

import jakarta.ws.rs.GET;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;
import org.eclipse.microprofile.config.inject.ConfigProperty;

/**
 * Endpoint de estado de International Fast Pay.
 *
 * Lo usan las sondas de Kubernetes (readiness y liveness) para saber si el
 * servicio responde, y sirve para comprobar qué entorno y qué versión están
 * desplegados: así se ve el efecto de los valores de Helm de cada entorno.
 * demostracion
 */
@Path("/estado")
public class EstadoResource {

    /** Entorno de ejecución (local, dev o prod). Viene de APP_ENTORNO. */
    @ConfigProperty(name = "app.entorno")
    String entorno;

    /** Versión desplegada: el tag de la imagen. Viene de APP_VERSION. */
    @ConfigProperty(name = "app.version")
    String version;

    @GET
    @Produces(MediaType.TEXT_PLAIN)
    public String estado() {
        return "International Fast Pay activo - entorno: " + entorno + " - version: " + version;
    }
}
