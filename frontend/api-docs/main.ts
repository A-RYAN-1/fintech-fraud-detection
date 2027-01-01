import SwaggerUI from "swagger-ui-dist/swagger-ui-es-bundle.js";
import "swagger-ui-dist/swagger-ui.css";
import "./page.css";
// The same file the backend's tests check every response against.
import spec from "../../backend/public/openapi.yaml?url";

SwaggerUI({
  url: spec,
  dom_id: "#api",
  deepLinking: true,
  docExpansion: "list",
  defaultModelsExpandDepth: -1,
  tryItOutEnabled: true,
  // Swagger UI gives its server picker no name for screen readers.
  onComplete: () => document.getElementById("servers")?.setAttribute("aria-label", "Server"),
});
