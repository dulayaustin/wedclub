import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="ruby-ui--accordion"
//
// Reveals/hides content by animating `grid-template-rows` between `0fr` and
// `1fr` (a pure-CSS technique). This animates to the content's natural height
// without measuring it, so it stays correct when the content is mounted while
// hidden (e.g. injected into a Sheet) and when rows are added/removed while open.
export default class extends Controller {
  static targets = ["icon", "content", "inner"];
  static values = {
    open: {
      type: Boolean,
      default: false,
    },
    rotateIcon: {
      type: Number,
      default: 180, // Default icon rotation (in degrees)
    },
  };

  connect() {
    // Apply the initial state without animating on first render.
    if (this.hasContentTarget) {
      const previousTransition = this.contentTarget.style.transition;
      this.contentTarget.style.transition = "none";
      this.render();
      this.contentTarget.offsetHeight; // force reflow so "none" takes effect
      this.contentTarget.style.transition = previousTransition;
    }
    this.connected = true;
  }

  // Toggle the 'open' value
  toggle() {
    this.openValue = !this.openValue;
  }

  // Handle changes in the 'open' value (skipped on the initial connect render)
  openValueChanged() {
    if (this.connected) this.render();
  }

  render() {
    this.openValue ? this.open() : this.close();
  }

  // Expand the accordion content
  open() {
    if (this.hasContentTarget) {
      this.contentTarget.style.gridTemplateRows = "1fr";
      // Once fully expanded, let absolutely-positioned children (e.g. the date
      // picker popover) escape the clipping wrapper.
      this.whenSettled(() => {
        if (this.openValue && this.hasInnerTarget) {
          this.innerTarget.style.overflow = "visible";
        }
      });
    }
    this.rotate(this.rotateIconValue);
  }

  // Collapse the accordion content
  close() {
    // Restore clipping before collapsing so content is hidden during the animation.
    if (this.hasInnerTarget) this.innerTarget.style.overflow = "hidden";
    if (this.hasContentTarget) this.contentTarget.style.gridTemplateRows = "0fr";
    this.rotate(0);
  }

  rotate(degrees) {
    if (this.hasIconTarget) this.iconTarget.style.transform = `rotate(${degrees}deg)`;
  }

  // Invoke the callback once the grid-template-rows transition finishes (or
  // immediately when there is no transition, e.g. during the initial render).
  whenSettled(callback) {
    if (!this.hasContentTarget) return callback();
    const duration = getComputedStyle(this.contentTarget).transitionDuration;
    if (!duration || duration === "0s") return callback();

    const handler = (event) => {
      if (event.target !== this.contentTarget || event.propertyName !== "grid-template-rows") return;
      this.contentTarget.removeEventListener("transitionend", handler);
      callback();
    };
    this.contentTarget.addEventListener("transitionend", handler);
  }
}
