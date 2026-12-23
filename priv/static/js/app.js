const csrf = document.querySelector("meta[name='csrf-token']").content;

// En pantallas estrechas el mes no cabe: se abre centrado en el día de hoy.
const IrAHoy = {
  mounted() {
    const hoy = this.el.querySelector(".dia.hoy");
    if (hoy) this.el.scrollLeft = hoy.offsetLeft - this.el.clientWidth / 2;
  },
};

// Si LiveView quita una modal abierta (al guardar o al ir atrás), Bootstrap no se
// entera: hay que retirar el fondo y devolver el desplazamiento a la página.
function limpiarModal(el) {
  bootstrap.Modal.getInstance(el)?.dispose();
  document.querySelectorAll(".modal-backdrop").forEach((fondo) => fondo.remove());
  document.body.classList.remove("modal-open");
  document.body.style.removeProperty("overflow");
  document.body.style.removeProperty("padding-right");
}

const ModalAbierta = {
  mounted() {
    this.el.addEventListener("shown.bs.modal", () => {
      this.el.querySelector("select, input")?.focus();
    });
    this.el.addEventListener("hidden.bs.modal", () => {
      this.js().exec(this.el.dataset.alCerrar);
    });
    bootstrap.Modal.getOrCreateInstance(this.el).show();
  },
  destroyed() {
    limpiarModal(this.el);
  },
};

const ModalConfirmar = {
  mounted() {
    this.el.addEventListener("show.bs.modal", ({ relatedTarget: boton }) => {
      const { id, accion, resumen } = boton.dataset;
      const texto = accion === "aprobar" ? "Aprobar" : "Rechazar";
      const aceptar = this.el.querySelector("#confirmar-aceptar");

      this.el.querySelector("#confirmar-titulo").textContent = `¿${texto} esta solicitud?`;
      this.el.querySelector("#confirmar-resumen").textContent = resumen;
      aceptar.textContent = texto;
      aceptar.className = `boton ${accion}`;
      aceptar.setAttribute("phx-value-id", id);
      aceptar.setAttribute("phx-value-accion", accion);
    });
  },
  destroyed() {
    limpiarModal(this.el);
  },
};

const liveSocket = new LiveView.LiveSocket("/live", Phoenix.Socket, {
  hooks: { IrAHoy, ModalAbierta, ModalConfirmar },
  longPollFallbackMs: 2500,
  params: { _csrf_token: csrf },
});
liveSocket.connect();
window.liveSocket = liveSocket;
