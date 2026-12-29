ws-desk-hub
===========

A standalone Zephyr workspace for **Desk Hub** — an LVGL and editable Lua app
runtime with companions and a local web UI for the Waveshare ESP32-S3 4.2" RLCD
display, plus native desktop simulation. The manifest selects Zephyr and the
libraries Desk Hub uses.

See the `Desk Hub application guide <applications/desk-hub/README.rst>`__ for
storage provisioning, Wi-Fi setup, Lua APIs, and firmware updates.

Set up a new workspace
----------------------

Install the host tools described in the `Zephyr getting-started guide
<https://docs.zephyrproject.org/latest/develop/getting_started/index.html>`__.
Use Bash on Linux (or a suitably configured WSL environment). Create a directory
for the workspace, then run:

.. code-block:: sh

   python3 -m venv .venv
   source .venv/bin/activate
   pip install west
   git clone https://github.com/janchri/ws-desk-hub.git
   west init -l ws-desk-hub
   west update
   west packages pip --install
   west zephyr-export
   west sdk install


Run commands from this **workspace root**, the directory containing ``.west/``,
``ws-desk-hub/``, and ``zephyr/``. In each new shell, activate ``.venv`` again.
To use an existing Zephyr workspace instead of creating a new one, clone
``ws-desk-hub`` into that workspace root, select its manifest, and fetch its
modules:

.. code-block:: sh

   source .venv/bin/activate
   git clone https://github.com/janchri/ws-desk-hub.git
   west config manifest.path ws-desk-hub
   west update

ESP32-S3 builds also need:

.. code-block:: sh

   west blobs fetch hal_espressif


Quickstart
----------

Run the native simulator (requires SDL2 development packages):

.. code-block:: sh

   west build -b native_sim/native/64 ws-desk-hub/applications/desk-hub -d build/desk-hub-lua-native
   mkdir -p desk-hub-sim
   cd desk-hub-sim
   ../build/desk-hub-lua-native/zephyr/zephyr.exe

Open http://127.0.0.1:8080 in a browser.

Build and flash the ESP32-S3 board with MCUboot:

.. code-block:: sh

   west build --sysbuild -b esp32s3_rlcd_4_2/esp32s3/procpu ws-desk-hub/applications/desk-hub -d build/desk-hub-flash
   west flash -d build/desk-hub-flash

Build and flash a fresh LittleFS ``/data`` image via USB (requires ``pip install littlefs-python``; overwrites existing ``/data``):

.. code-block:: sh

   rm -f storage.img
   python ws-desk-hub/applications/desk-hub/tools/prepare_storage.py storage.img
   esptool --port /dev/ttyACM0 write-flash 0x420000 storage.img

GitHub Actions builds three downloadable artifacts on each run:

* ``desk-hub-esp32s3``: ``zephyr.signed.bin`` for **Settings → Firmware** web updates
* ``desk-hub-data``: ``desk-hub-data.json.gz`` for **Settings → Data & Assets** web updates
* ``desk-hub-simulator``: portable Linux x86_64 ``zephyr.exe`` with ``data/`` (run ``chmod +x zephyr.exe`` after unzipping)

Workspace layout
----------------

.. list-table::
   :header-rows: 1

   * - Path under the workspace root
     - Purpose
   * - ``ws-desk-hub/``
     - This repository: Desk Hub application, tests, and west manifest
   * - ``zephyr/``, ``modules/``, ``bootloader/``
     - Projects fetched by ``west.yml``
   * - ``build/``, ``twister-out/``
     - Generated build and test output

Validate and contribute
-----------------------

C uses Zephyr's ``.clang-format``; Python uses the repository's Ruff
configuration. Install the pinned checks and local pre-commit hook:

.. code-block:: sh

   pip install -r ws-desk-hub/requirements.txt
   (cd ws-desk-hub && pre-commit install)
   (cd ws-desk-hub && pre-commit run --all-files)

Run the Python unit tests and Twister native tests from the workspace root:

.. code-block:: sh

   python -m unittest discover -s ws-desk-hub/tests/desk_hub -v
   west twister -T ws-desk-hub/tests/desk_hub/buttons -T ws-desk-hub/tests/desk_hub/settings -p native_sim/native/64 --inline-logs
