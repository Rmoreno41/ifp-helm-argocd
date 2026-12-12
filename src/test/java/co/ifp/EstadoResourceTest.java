package co.ifp;

import io.quarkus.test.junit.QuarkusTest;
import org.junit.jupiter.api.Test;

import static io.restassured.RestAssured.given;
import static org.hamcrest.CoreMatchers.is;

@QuarkusTest
class EstadoResourceTest {

    /** Sin variables de entorno, la app usa los valores por defecto de application.properties. */
    @Test
    void responde_que_el_servicio_esta_activo_con_su_entorno_y_version() {
        given()
            .when().get("/estado")
            .then()
            .statusCode(200)
            .body(is("International Fast Pay activo - entorno: local - version: desarrollo"));
    }
}
