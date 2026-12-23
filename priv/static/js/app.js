const csrf = document.querySelector("meta[name='csrf-token']").content;

// En pantallas estrechas el mes no cabe: se abre centrado en el día de hoy.
const IrAHoy = {
  mounted() {
    const hoy = this.el.querySelector(".dia.hoy");
    if (hoy) this.el.scrollLeft = hoy.offsetLeft - this.el.clientWidth / 2;
  },
};

const liveSocket = new LiveView.LiveSocket("/live", Phoenix.Socket, {
  hooks: { IrAHoy },
  longPollFallbackMs: 2500,
  params: { _csrf_token: csrf },
});
liveSocket.connect();
window.liveSocket = liveSocket;
