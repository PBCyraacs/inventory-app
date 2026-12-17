import { useEffect, useRef } from 'react'

// A pop-up window over the page, using the browser's own <dialog>.
// `children` is whatever is put between <Modal> and </Modal>.
function Modal({ title, onClose, children }) {
  const ref = useRef(null)                      // a handle on the real <dialog> element

  useEffect(() => {
    const dialog = ref.current
    dialog.showModal()
    return () => dialog.close()                 // also puts the keyboard focus back where it was
  }, [])

  // "cancel" is what the browser calls pressing Escape.
  return (
    <dialog ref={ref} aria-label={title} onCancel={(e) => { e.preventDefault(); onClose() }}>
      <h2>{title}</h2>
      {children}
    </dialog>
  )
}

export default Modal
