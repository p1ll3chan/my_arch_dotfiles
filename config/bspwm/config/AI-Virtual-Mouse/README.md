# AI Virtual Mouse Using Hand Gestures

The "AI Virtual Mouse Using Hand Gestures" project is a machine learning-based application that allows users to control their computer mouse using hand gestures. The project uses computer vision techniques to recognize hand gestures and convert them into mouse movements. The application utilizes deep learning models to accurately predict hand movements and provides a user-friendly interface for users to interact with their computer.

The project is designed to work on any computer with a camera, making it easily accessible to anyone interested in exploring the capabilities of computer vision and machine learning. The code for the project is available on a Github repository, making it open-source and available for contributions from the community.

## Dependencies -
Please install all the required dependencies.

openCV - (For image processing and drawing).

mediapipe - (For Hand Tracking).

autopy - (For controlling the mouse movement and click).

numpy.

## Installation
To use this project, follow the steps below:

1. Clone the repository:

```
git clone https://github.com/<USERNAME>/AI-Virtual-Mouse.git
```

2. Install the required dependencies using 'pip':

```
pip install -r requirements.txt
```

3. Run the main script:

```
aivirtualmouseproject.py
```

## How to Use

To use the virtual mouse, make sure your computer has a camera and follow the steps below:

1. Run the main script using the steps above.

2. Place your hand in front of the camera with your palm facing down.

3. Make a fist to activate the virtual mouse.

4. Move your fingure to move the mouse pointer.

5. Release your fist to click.

6. Touch thumb and for fingure to right-click.

7. Touch middle fingure and for fingure to left-click.

To exit the application, stop the code running using code editor or directle close the GUI window.

## Gesture trackpad (`virtual_mouse.py`) — Linux / X11

```
python virtual_mouse.py              # with preview window (ESC or q to quit)
python virtual_mouse.py --headless   # run in the background (Ctrl+C to quit)
python virtual_mouse.py --dry-run    # print detected actions, don't move the mouse
python virtual_mouse.py --record     # train it on YOUR hand (recommended)
python virtual_mouse.py --rules      # ignore the trained model, use built-in rules
```

The cursor works like a trackpad with pointer acceleration: move your hand
slowly for precise aiming, quickly to cross the screen. Make a fist or open
your palm to "lift" and reposition your hand without moving the cursor.

### Training on your hand
Run `--record`, press a number key for each gesture and hold that gesture for
5 seconds while moving and tilting your hand a little. Pressing a key again
re-records that gesture. Samples are saved to `gesture_data.npz` and used
automatically the next time you start the program.

| Hand pose (palm facing camera)        | Action                                  |
|---------------------------------------|-----------------------------------------|
| Index finger up                       | Move cursor                             |
| Thumb + index pinch, quick tap        | Left click (tap twice = double click)   |
| ~~Thumb + index pinch, hold & move~~  | Drag (disabled for now)                 |
| Thumb + middle pinch                  | Right click                             |
| Index + middle up, move hand          | Scroll (up/down/left/right)             |
| Index + middle + ring up, swipe       | 3-finger swipe (runs a `bspc` command)  |
| Fist / open palm                      | Lift (move hand, cursor stays)          |

Tuning values (pinch sensitivity, smoothing, scroll speed, swipe commands)
are at the top of `virtual_mouse.py`. The preview window shows the live
pinch ratios and finger states to help with tuning.

## Contributing

Contributions are welcome! Please feel free to submit a pull request or open an issue if you encounter any bugs or have any suggestions for improvement.

## License
This project is licensed under the MIT License - see the LICENSE file for details.
