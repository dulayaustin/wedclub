import { Controller } from "@hotwired/stimulus";
import {
  computePosition,
  flip,
  shift,
  offset,
  autoUpdate,
} from "@floating-ui/dom";

export default class extends Controller {
  static targets = ["trigger", "content"];
  static values = {
    open: { type: Boolean, default: false },
    options: { type: Object, default: {} },
    trigger: { type: String, default: "hover" },
  };

  connect() {
    this.closeTimeout = null;
    this.cleanup = null;
    // Cache the content node: with `portal` we relocate it to <body>, after which the
    // Stimulus `contentTarget` getter (scoped to this.element) could no longer find it.
    this.content = this.hasContentTarget ? this.contentTarget : null;
    this.addEventListeners();
  }

  disconnect() {
    this.removeEventListeners();
    if (this.cleanup) {
      this.cleanup();
    }
    // Remove the portaled content so it doesn't leak when the popover is torn down
    // (e.g. the surrounding modal closes).
    if (this.isPortal && this.content && this.content.parentElement === document.body) {
      this.content.remove();
    }
  }

  get isPortal() {
    return Boolean(this.optionsValue.portal);
  }

  addEventListeners() {
    if (this.triggerValue === "hover") {
      this.triggerTarget.addEventListener("mouseenter", this.handleMouseEnter);
      this.triggerTarget.addEventListener("mouseleave", this.handleMouseLeave);
      this.content.addEventListener("mouseenter", this.handleMouseEnter);
      this.content.addEventListener("mouseleave", this.handleMouseLeave);
    } else if (this.triggerValue === "click") {
      this.triggerTarget.addEventListener("click", this.handleClick);
      document.addEventListener("click", this.handleOutsideClick);
    }
  }

  removeEventListeners() {
    this.triggerTarget.removeEventListener("mouseenter", this.handleMouseEnter);
    this.triggerTarget.removeEventListener("mouseleave", this.handleMouseLeave);
    this.content.removeEventListener("mouseenter", this.handleMouseEnter);
    this.content.removeEventListener("mouseleave", this.handleMouseLeave);
    this.triggerTarget.removeEventListener("click", this.handleClick);
    document.removeEventListener("click", this.handleOutsideClick);
  }

  handleMouseEnter = () => {
    clearTimeout(this.closeTimeout);
    this.openValue = true;
    this.showPopover();
  };

  handleMouseLeave = () => {
    this.closeTimeout = setTimeout(() => {
      this.openValue = false;
      this.hidePopover();
    }, 100);
  };

  handleClick = (event) => {
    event.stopPropagation();
    this.openValue = !this.openValue;
    this.openValue ? this.showPopover() : this.hidePopover();
  };

  handleOutsideClick = (event) => {
    if (
      this.openValue &&
      !this.element.contains(event.target) &&
      !this.content.contains(event.target)
    ) {
      this.openValue = false;
      this.hidePopover();
    }
  };

  showPopover() {
    // Relocate to <body> so an ancestor's `overflow`/`transform` (e.g. a modal box)
    // can't clip the floating content. Fixed positioning then keeps it viewport-anchored.
    if (this.isPortal && this.content.parentElement !== document.body) {
      this.content.style.position = "fixed";
      document.body.appendChild(this.content);
    }
    this.content.classList.remove("hidden");
    this.updatePosition();
  }

  hidePopover() {
    this.content.classList.add("hidden");
    if (this.cleanup) {
      this.cleanup();
    }
  }

  updatePosition() {
    if (this.cleanup) {
      this.cleanup();
    }

    this.cleanup = autoUpdate(this.triggerTarget, this.content, () => {
      computePosition(this.triggerTarget, this.content, {
        strategy: this.isPortal ? "fixed" : "absolute",
        placement: this.optionsValue.placement || "bottom",
        middleware: [flip(), shift(), offset(8)],
      }).then(({ x, y }) => {
        Object.assign(this.content.style, {
          left: `${x}px`,
          top: `${y}px`,
        });
      });
    });
  }
}
